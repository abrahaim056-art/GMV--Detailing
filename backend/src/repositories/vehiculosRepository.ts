import { ResultSetHeader, RowDataPacket } from "mysql2";
import { pool } from "../config/database";
import { Vehiculo } from "../types/usuario";

interface FilaVehiculo extends RowDataPacket {
  id: number;
  cliente_id: number;
  descripcion: string;
  categoria: string;
}

function convertirFila(fila: FilaVehiculo): Vehiculo {
  return {
    id: fila.id,
    clienteId: fila.cliente_id,
    descripcion: fila.descripcion,
    categoria: fila.categoria,
  };
}

// Obtener los vehículos activos de un cliente.
export async function obtenerPorUsuario(
  clienteId: number
): Promise<Vehiculo[]> {
  const [filas] = await pool.query<FilaVehiculo[]>(
    `SELECT id, cliente_id, descripcion, categoria
     FROM vehiculos
     WHERE cliente_id = ?
       AND activo = TRUE
     ORDER BY id`,
    [clienteId]
  );

  return filas.map(convertirFila);
}

// Obtener un vehículo por su ID.
export async function obtenerPorId(
  id: number
): Promise<Vehiculo | null> {
  const [filas] = await pool.query<FilaVehiculo[]>(
    `SELECT id, cliente_id, descripcion, categoria
     FROM vehiculos
     WHERE id = ?
       AND activo = TRUE`,
    [id]
  );

  return filas.length > 0
    ? convertirFila(filas[0])
    : null;
}

// Comprobar si el cliente ya tiene registrado el vehículo.
export async function existeVehiculo(
  clienteId: number,
  descripcion: string,
  categoria: string
): Promise<boolean> {
  const [filas] = await pool.query<RowDataPacket[]>(
    `SELECT COUNT(*) AS total
     FROM vehiculos
     WHERE cliente_id = ?
       AND LOWER(TRIM(descripcion)) = LOWER(TRIM(?))
       AND categoria = ?
       AND activo = TRUE`,
    [clienteId, descripcion, categoria]
  );

  return filas[0].total > 0;
}

// Registrar un vehículo asociado a un cliente.
export async function crear(
  clienteId: number,
  descripcion: string,
  categoria: string
): Promise<number> {
  const [resultado] = await pool.query<ResultSetHeader>(
    `INSERT INTO vehiculos (
      cliente_id,
      descripcion,
      categoria,
      activo
    ) VALUES (?, ?, ?, TRUE)`,
    [clienteId, descripcion.trim(), categoria]
  );

  return resultado.insertId;
}