import { ResultSetHeader, RowDataPacket } from "mysql2";
import { pool } from "../config/database";
import { DatosServicio, Servicio, TipoServicio } from "../types/cita";

interface FilaServicio extends RowDataPacket {
  id: number;
  nombre: string;
  descripcion: string;
  precio: string;
  minutos: number;
  tipo: TipoServicio;
  activo: number;
}

const COLUMNAS = "id, nombre, descripcion, precio, minutos, tipo, activo";

// Convertir los datos de MySQL al formato del frontend.
function convertirFila(fila: FilaServicio): Servicio {
  return {
    id: String(fila.id),
    nombre: fila.nombre,
    descripcion: fila.descripcion,
    precio: Number(fila.precio),
    minutos: fila.minutos,
    tipo: fila.tipo,
    activo: Boolean(fila.activo),
  };
}

// Obtener únicamente los servicios activos.
export async function obtenerTodos(): Promise<Servicio[]> {
  const [filas] = await pool.query<FilaServicio[]>(
    `SELECT ${COLUMNAS}
     FROM servicios
     WHERE activo = TRUE
     ORDER BY tipo = 'extra', precio, nombre`
  );

  return filas.map(convertirFila);
}

// Obtener un servicio por su ID, aunque esté desactivado.
export async function obtenerPorId(
  id: string
): Promise<Servicio | null> {
  const idNumerico = Number(id);

  if (!Number.isSafeInteger(idNumerico) || idNumerico <= 0) {
    return null;
  }

  const [filas] = await pool.query<FilaServicio[]>(
    `SELECT ${COLUMNAS}
     FROM servicios
     WHERE id = ?`,
    [idNumerico]
  );

  if (filas.length === 0) {
    return null;
  }

  return convertirFila(filas[0]);
}

// Comprobar si existe un servicio con el mismo nombre.
export async function existeNombre(
  nombre: string,
  idIgnorar?: string
): Promise<boolean> {
  const [filas] = await pool.query<RowDataPacket[]>(
    `SELECT COUNT(*) AS total
     FROM servicios
     WHERE LOWER(nombre) = LOWER(?)
       AND id <> ?`,
    [nombre, idIgnorar ? Number(idIgnorar) : 0]
  );

  return filas[0].total > 0;
}

// Crear un servicio.
// MySQL genera automáticamente su ID.
export async function crear(
  datos: DatosServicio
): Promise<Servicio> {
  const [resultado] = await pool.query<ResultSetHeader>(
    `INSERT INTO servicios (
      nombre,
      descripcion,
      precio,
      minutos,
      tipo
    ) VALUES (?, ?, ?, ?, ?)`,
    [
      datos.nombre,
      datos.descripcion,
      datos.precio,
      datos.minutos,
      datos.tipo,
    ]
  );

  const idNuevo = resultado.insertId;

  const creado = await obtenerPorId(String(idNuevo));

  if (!creado) {
    throw new Error(
      "No se pudo leer el servicio recién creado."
    );
  }

  return creado;
}

// Actualizar los datos de un servicio.
export async function actualizar(
  id: string,
  datos: DatosServicio
): Promise<Servicio> {
  const idNumerico = Number(id);

  if (!Number.isSafeInteger(idNumerico) || idNumerico <= 0) {
    throw new Error("El ID del servicio no es válido.");
  }

  await pool.query<ResultSetHeader>(
    `UPDATE servicios
     SET nombre = ?,
         descripcion = ?,
         precio = ?,
         minutos = ?,
         tipo = ?
     WHERE id = ?`,
    [
      datos.nombre,
      datos.descripcion,
      datos.precio,
      datos.minutos,
      datos.tipo,
      idNumerico,
    ]
  );

  const actualizado = await obtenerPorId(id);

  if (!actualizado) {
    throw new Error(
      "No se pudo leer el servicio actualizado."
    );
  }

  return actualizado;
}

// Desactivar un servicio sin eliminarlo de la base de datos.
// Las citas anteriores conservan sus servicios asociados.
export async function desactivar(
  id: string
): Promise<void> {
  const idNumerico = Number(id);

  if (!Number.isSafeInteger(idNumerico) || idNumerico <= 0) {
    throw new Error("El ID del servicio no es válido.");
  }

  await pool.query(
    `UPDATE servicios
     SET activo = FALSE
     WHERE id = ?`,
    [idNumerico]
  );
}