import { ResultSetHeader, RowDataPacket } from "mysql2";
import { pool } from "../config/database";
import { Cliente, DatosCliente } from "../types/cliente";

interface FilaCliente extends RowDataPacket {
  id: number;
  nombre: string;
  telefono: string | null;
  correo: string | null;
  activo: number;
  creado_en: string;
}

const COLUMNAS = "id, nombre, telefono, correo, activo, creado_en";

function convertirFila(fila: FilaCliente): Cliente {
  return {
    id: fila.id,
    nombre: fila.nombre,
    telefono: fila.telefono || "",
    correo: fila.correo || "",
    activo: Boolean(fila.activo),
    creadoEn: fila.creado_en,
  };
}

// Solo los clientes activos, los más recientes primero.
export async function obtenerTodos(): Promise<Cliente[]> {
  const [filas] = await pool.query<FilaCliente[]>(
    `SELECT ${COLUMNAS}
     FROM clientes
     WHERE activo = TRUE
     ORDER BY id DESC`
  );

  return filas.map(convertirFila);
}

// Obtener un cliente por su ID.
export async function obtenerPorId(
  id: number
): Promise<Cliente | null> {
  const [filas] = await pool.query<FilaCliente[]>(
    `SELECT ${COLUMNAS}
     FROM clientes
     WHERE id = ?`,
    [id]
  );

  if (filas.length === 0) {
    return null;
  }

  return convertirFila(filas[0]);
}

// Comprobar si existe un cliente con ese correo.
export async function existeCorreo(
  correo: string,
  idIgnorar?: number
): Promise<boolean> {
  if (correo === "") {
    return false;
  }

  const [filas] = await pool.query<RowDataPacket[]>(
    `SELECT COUNT(*) AS total
     FROM clientes
     WHERE LOWER(correo) = LOWER(?)
       AND id <> ?`,
    [correo, idIgnorar || 0]
  );

  return filas[0].total > 0;
}

// Comprobar si existe un cliente activo con ese teléfono.
export async function existeTelefono(
  telefono: string,
  idIgnorar?: number
): Promise<boolean> {
  if (telefono === "") {
    return false;
  }

  const [filas] = await pool.query<RowDataPacket[]>(
    `SELECT COUNT(*) AS total
     FROM clientes
     WHERE activo = TRUE
       AND telefono = ?
       AND id <> ?`,
    [telefono, idIgnorar || 0]
  );

  return filas[0].total > 0;
}

// Crear un cliente.
export async function crear(
  datos: DatosCliente
): Promise<Cliente> {
  const [resultado] = await pool.query<ResultSetHeader>(
    `INSERT INTO clientes (
      nombre,
      telefono,
      correo
    ) VALUES (?, ?, ?)`,
    [
      datos.nombre,
      datos.telefono || null,
      datos.correo || null,
    ]
  );

  const creado = await obtenerPorId(resultado.insertId);

  if (!creado) {
    throw new Error("No se pudo leer el cliente recién creado.");
  }

  return creado;
}

// Actualizar los datos de un cliente.
export async function actualizar(
  id: number,
  datos: DatosCliente
): Promise<Cliente> {
  await pool.query<ResultSetHeader>(
    `UPDATE clientes
     SET nombre = ?,
         telefono = ?,
         correo = ?
     WHERE id = ?`,
    [
      datos.nombre,
      datos.telefono || null,
      datos.correo || null,
      id,
    ]
  );

  const actualizado = await obtenerPorId(id);

  if (!actualizado) {
    throw new Error("No se pudo leer el cliente actualizado.");
  }

  return actualizado;
}

// Desactivar un cliente sin eliminar sus registros.
export async function desactivar(
  id: number
): Promise<void> {
  await pool.query(
    "UPDATE clientes SET activo = FALSE WHERE id = ?",
    [id]
  );
}