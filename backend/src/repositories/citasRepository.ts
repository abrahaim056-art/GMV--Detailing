import { ResultSetHeader, RowDataPacket } from "mysql2";
import { pool } from "../config/database";
import {
  Cita,
  DatosCitaNueva,
  EstadoCita,
  ServicioDeCita,
} from "../types/cita";

interface FilaCita extends RowDataPacket {
  id: number;
  cliente_id: number;
  cliente: string;
  telefono: string | null;
  correo: string | null;
  vehiculo: string;
  categoria: string;
  fecha: string;
  hora: string;
  estado: EstadoCita;
  servicios_ids: string | null;
}

const CONSULTA_BASE = `
  SELECT
    c.id,
    c.cliente_id,
    cl.nombre AS cliente,
    cl.telefono,
    cl.correo,
    v.descripcion AS vehiculo,
    v.categoria,
    DATE_FORMAT(c.fecha, '%Y-%m-%d') AS fecha,
    c.hora,
    c.estado,
    (
      SELECT GROUP_CONCAT(cs.servicio_id)
      FROM cita_servicios cs
      WHERE cs.cita_id = c.id
    ) AS servicios_ids
  FROM citas c
  INNER JOIN clientes cl ON cl.id = c.cliente_id
  INNER JOIN vehiculos v ON v.id = c.vehiculo_id
`;

// Convierte una fila al formato utilizado por el frontend.
function convertirFila(fila: FilaCita): Cita {
  const serviciosIds = fila.servicios_ids
    ? fila.servicios_ids.split(",")
    : [];

  return {
    id: fila.id,
    usuarioId: fila.cliente_id,
    cliente: fila.cliente,
    telefono: fila.telefono || "",
    correo: fila.correo || "",
    vehiculo: fila.vehiculo,
    categoria: fila.categoria,
    serviciosIds: serviciosIds,
    servicios: [],
    total: 0,
    minutos: 0,
    fecha: fila.fecha,
    hora: fila.hora.slice(0, 5),
    estado: fila.estado,
  };
}

interface FilaServicioDeCita extends RowDataPacket {
  cita_id: number;
  servicio_id: number;
  nombre: string;
  minutos: number;
  precio_aplicado: string;
}

// Agrega los servicios, precios y duración de cada cita.
async function agregarDetalle(citas: Cita[]): Promise<void> {
  if (citas.length === 0) {
    return;
  }

  const ids = citas.map((cita) => cita.id);

  const [filas] = await pool.query<FilaServicioDeCita[]>(
    `
      SELECT
        cs.cita_id,
        cs.servicio_id,
        s.nombre,
        s.minutos,
        cs.precio_aplicado
      FROM cita_servicios cs
      INNER JOIN servicios s ON s.id = cs.servicio_id
      WHERE cs.cita_id IN (?)
      ORDER BY
        s.tipo = 'extra',
        cs.precio_aplicado DESC,
        s.nombre
    `,
    [ids]
  );

  for (const cita of citas) {
    const lista: ServicioDeCita[] = [];
    let total = 0;
    let minutos = 0;

    for (const fila of filas) {
      if (fila.cita_id === cita.id) {
        const precio = Number(fila.precio_aplicado);

        lista.push({
          id: String(fila.servicio_id),
          nombre: fila.nombre,
          precio: precio,
          minutos: fila.minutos,
        });

        total += precio;
        minutos += fila.minutos;
      }
    }

    cita.servicios = lista;
    cita.total = total;
    cita.minutos = minutos;
  }
}

// Obtener todas las citas aplicando filtros.
export async function obtenerTodas(filtros: {
  fecha?: string;
  estado?: string;
  usuarioId?: number;
}): Promise<Cita[]> {
  const condiciones: string[] = [];
  const valores: (string | number)[] = [];

  if (filtros.fecha) {
    condiciones.push("c.fecha = ?");
    valores.push(filtros.fecha);
  }

  if (filtros.estado) {
    condiciones.push("c.estado = ?");
    valores.push(filtros.estado);
  }

  if (filtros.usuarioId !== undefined) {
    condiciones.push("c.cliente_id = ?");
    valores.push(filtros.usuarioId);
  }

  let consulta = CONSULTA_BASE;

  if (condiciones.length > 0) {
    consulta += " WHERE " + condiciones.join(" AND ");
  }

  consulta += " ORDER BY c.fecha, c.hora";

  const [filas] = await pool.query<FilaCita[]>(
    consulta,
    valores
  );

  const citas = filas.map(convertirFila);

  await agregarDetalle(citas);

  return citas;
}

// Obtener una cita por su ID.
export async function obtenerPorId(
  id: number
): Promise<Cita | null> {
  const [filas] = await pool.query<FilaCita[]>(
    CONSULTA_BASE + " WHERE c.id = ?",
    [id]
  );

  if (filas.length === 0) {
    return null;
  }

  const cita = convertirFila(filas[0]);

  await agregarDetalle([cita]);

  return cita;
}

// Verificar si el horario está ocupado.
export async function existeCitaEnHorario(
  fecha: string,
  hora: string
): Promise<boolean> {
  const [filas] = await pool.query<RowDataPacket[]>(
    `
      SELECT COUNT(*) AS total
      FROM citas
      WHERE fecha = ?
        AND hora = ?
        AND estado NOT IN (
          'Cancelado',
          'No se presentó'
        )
    `,
    [fecha, hora]
  );

  return filas[0].total > 0;
}

// Crear una cita, sus servicios y su historial inicial.
export async function crear(
  datos: DatosCitaNueva,
  esInvitado = false
): Promise<number> {
  const conexion = await pool.getConnection();

  try {
    await conexion.beginTransaction();

    let clienteId = datos.usuarioId;
    let vehiculoId = datos.vehiculoId;

    const nombre = datos.cliente.trim();
    const correo = (datos.correo || "").trim().toLowerCase();
    const telefono = (datos.telefono || "").trim();
    const descripcionVehiculo = datos.vehiculo.trim();
    // Registrar al invitado sin asociarlo a una cuenta existente.
if (esInvitado) {
  const [clienteNuevo] =
    await conexion.query<ResultSetHeader>(
      `
        INSERT INTO clientes (
          nombre,
          telefono,
          correo,
          contrasena_hash
        )
        VALUES (?, ?, ?, NULL)
      `,
      [nombre, telefono, correo || null]
    );

  clienteId = clienteNuevo.insertId;
  vehiculoId = null;
}

    // Buscar al cliente antes de registrarlo.
    if (clienteId === null) {
      if (correo !== "") {
        const [clientesExistentes] =
          await conexion.query<RowDataPacket[]>(
            `
              SELECT id, activo
              FROM clientes
              WHERE correo = ?
              FOR UPDATE
            `,
            [correo]
          );

        if (clientesExistentes.length > 0) {
          if (!clientesExistentes[0].activo) {
            throw new Error("El cliente está desactivado.");
          }

          clienteId = Number(clientesExistentes[0].id);
        }
      }

      // Registrar únicamente si todavía no existe.
      if (clienteId === null) {
        try {
          const [clienteNuevo] =
            await conexion.query<ResultSetHeader>(
              `
                INSERT INTO clientes (
                  nombre,
                  telefono,
                  correo
                )
                VALUES (?, ?, ?)
              `,
              [
                nombre,
                telefono || null,
                correo || null,
              ]
            );

          clienteId = clienteNuevo.insertId;

        } catch (error) {
          // Si otra solicitud registró el mismo correo,
          // recuperar el cliente existente.
          const errorMySQL = error as { code?: string };

          if (
            errorMySQL.code !== "ER_DUP_ENTRY" ||
            correo === ""
          ) {
            throw error;
          }

          const [existentes] =
            await conexion.query<RowDataPacket[]>(
              `
                SELECT id, activo
                FROM clientes
                WHERE correo = ?
                FOR UPDATE
              `,
              [correo]
            );

          if (existentes.length === 0) {
            throw error;
          }

          if (!existentes[0].activo) {
            throw new Error("El cliente está desactivado.");
          }

          clienteId = Number(existentes[0].id);
        }
      }
    }

    // Comprobar que el cliente exista y esté activo.
    const [clientes] =
      await conexion.query<RowDataPacket[]>(
        `
          SELECT id
          FROM clientes
          WHERE id = ?
            AND activo = TRUE
          FOR UPDATE
        `,
        [clienteId]
      );

    if (clientes.length === 0) {
      throw new Error(
        "El cliente no existe o está desactivado."
      );
    }

    // Buscar o registrar el vehículo.
    if (vehiculoId === null) {
      const [vehiculosExistentes] =
        await conexion.query<RowDataPacket[]>(
          `
            SELECT id
            FROM vehiculos
            WHERE cliente_id = ?
              AND LOWER(descripcion) = LOWER(?)
              AND categoria = ?
              AND activo = TRUE
            ORDER BY id
            LIMIT 1
            FOR UPDATE
          `,
          [
            clienteId,
            descripcionVehiculo,
            datos.categoria,
          ]
        );

      if (vehiculosExistentes.length > 0) {
        // Reutilizar el vehículo existente.
        vehiculoId = Number(vehiculosExistentes[0].id);

      } else {
        // Registrar un vehículo nuevo.
        const [vehiculoNuevo] =
          await conexion.query<ResultSetHeader>(
            `
              INSERT INTO vehiculos (
                cliente_id,
                descripcion,
                categoria
              )
              VALUES (?, ?, ?)
            `,
            [
              clienteId,
              descripcionVehiculo,
              datos.categoria,
            ]
          );

        vehiculoId = vehiculoNuevo.insertId;
      }
    }

    // Verificar que el vehículo pertenezca al cliente.
    const [vehiculos] =
      await conexion.query<RowDataPacket[]>(
        `
          SELECT id
          FROM vehiculos
          WHERE id = ?
            AND cliente_id = ?
            AND activo = TRUE
          FOR UPDATE
        `,
        [vehiculoId, clienteId]
      );

    if (vehiculos.length === 0) {
      throw new Error(
        "El vehículo no existe, está desactivado o no pertenece al cliente."
      );
    }

    // Registrar la cita.
    const [resultado] =
      await conexion.query<ResultSetHeader>(
        `
          INSERT INTO citas (
            cliente_id,
            vehiculo_id,
            fecha,
            hora,
            estado
          )
          VALUES (?, ?, ?, ?, 'Agendado')
        `,
        [
          clienteId,
          vehiculoId,
          datos.fecha,
          datos.hora,
        ]
      );

    const idNuevo = resultado.insertId;

    // Guardar los servicios con su precio actual.
    for (const idServicio of datos.serviciosIds) {
      const servicioId = Number(idServicio);

      if (
        !Number.isSafeInteger(servicioId) ||
        servicioId <= 0
      ) {
        throw new Error(
          "El ID del servicio no es válido."
        );
      }

      const [servicioInsertado] =
        await conexion.query<ResultSetHeader>(
          `
            INSERT INTO cita_servicios (
              cita_id,
              servicio_id,
              precio_aplicado
            )
            SELECT ?, id, precio
            FROM servicios
            WHERE id = ?
              AND activo = TRUE
          `,
          [idNuevo, servicioId]
        );

      if (servicioInsertado.affectedRows !== 1) {
        throw new Error(
          "El servicio " + idServicio + " no está disponible."
        );
      }
    }

    // Registrar el estado inicial.
    await conexion.query(
      `
        INSERT INTO historial_estados (
          cita_id,
          estado
        )
        VALUES (?, 'Agendado')
      `,
      [idNuevo]
    );

    await conexion.commit();

    return idNuevo;

  } catch (error) {
    await conexion.rollback();
    throw error;

  } finally {
    conexion.release();
  }
}

// Cambiar el estado y guardar el historial.
export async function cambiarEstado(
  id: number,
  estado: EstadoCita
): Promise<void> {
  const conexion = await pool.getConnection();

  try {
    await conexion.beginTransaction();

    await conexion.query(
      `
        UPDATE citas
        SET estado = ?
        WHERE id = ?
      `,
      [estado, id]
    );

    await conexion.query(
      `
        INSERT INTO historial_estados (
          cita_id,
          estado
        )
        VALUES (?, ?)
      `,
      [id, estado]
    );

    await conexion.commit();

  } catch (error) {
    await conexion.rollback();
    throw error;

  } finally {
    conexion.release();
  }
 
}
 export async function crearInvitado(
  datos: DatosCitaNueva
): Promise<number> {
  return crear(
    {
      ...datos,
      usuarioId: null,
      vehiculoId: null,
    },
    true
  );
}