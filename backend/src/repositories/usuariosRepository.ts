import { ResultSetHeader, RowDataPacket } from "mysql2";
import { pool } from "../config/database";
import { Usuario, UsuarioConClave } from "../types/usuario";

interface FilaUsuario extends RowDataPacket {
  id: number;
  nombre: string;
  correo: string;
  contrasena_hash: string;
  activo: number;
}

function convertirFila(fila: FilaUsuario): UsuarioConClave {
  return {
    id: fila.id,
    nombre: fila.nombre,
    correo: fila.correo,
    contrasenaHash: fila.contrasena_hash,
    activo: Boolean(fila.activo),
  };
}

// Buscar encargado por correo electrónico.
export async function buscarPorCorreo(
  correo: string
): Promise<UsuarioConClave | null> {
  const [filas] = await pool.query<FilaUsuario[]>(
    `SELECT id, nombre, correo, contrasena_hash, activo
     FROM encargados
     WHERE correo = ? AND activo = 1`,
    [correo]
  );

  if (filas.length === 0) {
    return null;
  }

  return convertirFila(filas[0]);
}

// Buscar encargado por ID sin devolver la contraseña.
export async function buscarPorId(
  id: number
): Promise<Usuario | null> {
  const [filas] = await pool.query<FilaUsuario[]>(
    `SELECT id, nombre, correo, activo
     FROM encargados
     WHERE id = ? AND activo = 1`,
    [id]
  );

  if (filas.length === 0) {
    return null;
  }

  return {
    id: filas[0].id,
    nombre: filas[0].nombre,
    correo: filas[0].correo,
    activo: Boolean(filas[0].activo),
  };
}

// Crear un nuevo encargado.
export async function crear(datos: {
  nombre: string;
  correo: string;
  contrasenaHash: string;
}): Promise<number> {
  const [resultado] = await pool.query<ResultSetHeader>(
    `INSERT INTO encargados (
      nombre,
      correo,
      contrasena_hash,
      activo
    ) VALUES (?, ?, ?, 1)`,
    [
      datos.nombre,
      datos.correo,
      datos.contrasenaHash,
    ]
  );

  return resultado.insertId;
}

// ¿Ya existe una cuenta con ese correo? Cuenta también las inactivas,
// porque la base de datos no permite repetir correos.
export async function existeCorreo(correo: string): Promise<boolean> {
  const [filas] = await pool.query<RowDataPacket[]>(
    "SELECT COUNT(*) AS total FROM encargados WHERE correo = ?",
    [correo]
  );
  return filas[0].total > 0;
}