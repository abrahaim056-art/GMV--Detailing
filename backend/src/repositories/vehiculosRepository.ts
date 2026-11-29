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

  if (filas.length === 0) {
    return null;
  }

  return convertirFila(filas[0]);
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
    [clienteId, descripcion, categoria]
  );

  return resultado.insertId;
}