import { ResultSetHeader, RowDataPacket } from "mysql2";
import { pool } from "../config/database";
import { Notificacion } from "../types/usuario";

interface FilaNotificacion extends RowDataPacket {
  id: number;
  cita_id: number | null;
  mensaje: string;
  leida: number;
  creada_en: string;
}

// Crear una notificación para un cliente.
export async function crear(
  clienteId: number,
  citaId: number,
  mensaje: string
): Promise<void> {
  await pool.query(
    `INSERT INTO notificaciones (
      cliente_id,
      cita_id,
      mensaje
    ) VALUES (?, ?, ?)`,
    [clienteId, citaId, mensaje]
  );
}

// Obtener las notificaciones de un cliente.
export async function obtenerPorUsuario(
  clienteId: number
): Promise<Notificacion[]> {
  const [filas] = await pool.query<FilaNotificacion[]>(
    `SELECT id, cita_id, mensaje, leida, creada_en
     FROM notificaciones
     WHERE cliente_id = ?
     ORDER BY id DESC`,
    [clienteId]
  );

  const notificaciones: Notificacion[] = [];

  for (const fila of filas) {
    notificaciones.push({
      id: fila.id,
      citaId: fila.cita_id,
      mensaje: fila.mensaje,
      leida: Boolean(fila.leida),
      creadaEn: fila.creada_en,
    });
  }

  return notificaciones;
}

// Marcar una notificación como leída.
// Devuelve false si no existe o pertenece a otro cliente.
export async function marcarLeida(
  id: number,
  clienteId: number
): Promise<boolean> {
  const [resultado] = await pool.query<ResultSetHeader>(
    `UPDATE notificaciones
     SET leida = TRUE
     WHERE id = ? AND cliente_id = ?`,
    [id, clienteId]
  );

  return resultado.affectedRows > 0;
}