import { ResultSetHeader, RowDataPacket } from "mysql2";
import { pool } from "../config/database";
import { PeticionAutenticada } from "../middleware/autenticacion";
import { cifrar, comparar } from "../utils/contrasenas";
import { crearToken } from "../utils/token";
import { asyncHandler } from "../utils/asyncHandler";
import {
  validarInicioSesion,
  validarRegistro,
} from "../utils/reglasUsuarios";
import * as clientesRepository from "../repositories/clientesRepository";

interface FilaCliente extends RowDataPacket {
  id: number;
  nombre: string;
  telefono: string | null;
  correo: string;
  contrasena_hash: string | null;
  activo: number;
}

// Registrar una cuenta de cliente.
export const registrarCliente = asyncHandler(async (req, res) => {
  const datos = req.body;

  const errores = validarRegistro(datos);

  if (errores.length > 0) {
    res.status(400).json({
      mensaje: "Hay datos incorrectos.",
      errores,
    });
    return;
  }

  const nombre = datos.nombre.trim();
  const telefono = (datos.telefono || "").trim();
  const correo = datos.correo.trim().toLowerCase();

  const [existentes] = await pool.query<FilaCliente[]>(
    `SELECT id, contrasena_hash, activo
     FROM clientes
     WHERE correo = ?`,
    [correo]
  );

  if (existentes.length > 0) {
    res.status(409).json({
      mensaje: existentes[0].contrasena_hash
        ? "Ya existe una cuenta con ese correo."
        : "Tu correo ya está registrado como cliente. Contacta al encargado para habilitar tu cuenta.",
    });
    return;
  }

  const contrasenaHash = await cifrar(datos.contrasena);

  const [resultado] = await pool.query<ResultSetHeader>(
    `INSERT INTO clientes (
      nombre,
      telefono,
      correo,
      contrasena_hash,
      activo
    ) VALUES (?, ?, ?, ?, TRUE)`,
    [
      nombre,
      telefono || null,
      correo,
      contrasenaHash,
    ]
  );

  const id = resultado.insertId;

  const token = crearToken({
    id,
    rol: "cliente",
  });

  res.status(201).json({
    token,
    usuario: {
      id,
      nombre,
      telefono,
      correo,
      activo: true,
      rol: "cliente",
    },
  });
});

// Inicio de sesión del cliente.
export const iniciarSesionCliente = asyncHandler(async (req, res) => {
  const datos = req.body;

  const errores = validarInicioSesion(datos);

  if (errores.length > 0) {
    res.status(400).json({
      mensaje: "Hay datos incorrectos.",
      errores,
    });
    return;
  }

  const correo = datos.correo.trim().toLowerCase();

  const [filas] = await pool.query<FilaCliente[]>(
    `SELECT id, nombre, telefono, correo,
            contrasena_hash, activo
     FROM clientes
     WHERE correo = ?
       AND activo = TRUE
       AND contrasena_hash IS NOT NULL`,
    [correo]
  );

  const cliente = filas[0];

  if (!cliente || !cliente.contrasena_hash) {
    res.status(401).json({
      mensaje: "El correo o la contraseña no son correctos.",
    });
    return;
  }

  const coincide = await comparar(
    datos.contrasena,
    cliente.contrasena_hash
  );

  if (!coincide) {
    res.status(401).json({
      mensaje: "El correo o la contraseña no son correctos.",
    });
    return;
  }

  const token = crearToken({
    id: cliente.id,
    rol: "cliente",
  });

  res.json({
    token,
    usuario: {
      id: cliente.id,
      nombre: cliente.nombre,
      telefono: cliente.telefono || "",
      correo: cliente.correo,
      activo: Boolean(cliente.activo),
      rol: "cliente",
    },
  });
});

// Obtener el perfil del cliente autenticado.
export const obtenerPerfilCliente =
  asyncHandler<PeticionAutenticada>(async (req, res) => {
    if (!req.usuario) {
      res.status(401).json({
        mensaje: "Necesitas iniciar sesión.",
      });
      return;
    }

    if (req.usuario.rol !== "cliente") {
      res.status(403).json({
        mensaje: "No tienes permisos.",
      });
      return;
    }

    const [filas] = await pool.query<FilaCliente[]>(
      `SELECT id, nombre, telefono, correo, activo
       FROM clientes
       WHERE id = ?
         AND activo = TRUE
         AND contrasena_hash IS NOT NULL`,
      [req.usuario.id]
    );

    if (filas.length === 0) {
      res.status(404).json({
        mensaje: "No encontramos tu cuenta.",
      });
      return;
    }

    const cliente = filas[0];

    res.json({
      id: cliente.id,
      nombre: cliente.nombre,
      telefono: cliente.telefono || "",
      correo: cliente.correo,
      activo: Boolean(cliente.activo),
      rol: "cliente",
    });
    
  });
  export const actualizarTelefonoCliente =
  asyncHandler<PeticionAutenticada>(async (req, res) => {
    if (!req.usuario || req.usuario.rol !== "cliente") {
      res.status(403).json({ mensaje: "No tienes permisos." });
      return;
    }

    const id = req.usuario.id;
    const telefono = req.body?.telefono;

    if (
      typeof telefono !== "string" ||
      !/^\d{10}$/.test(telefono.trim())
    ) {
      res.status(400).json({
        mensaje: "El teléfono debe contener 10 dígitos.",
      });
      return;
    }

    const nuevoTelefono = telefono.trim();

    const cliente = await clientesRepository.obtenerPorId(id);

    if (!cliente || !cliente.activo) {
      res.status(404).json({
        mensaje: "No encontramos tu cuenta.",
      });
      return;
    }

    if (await clientesRepository.existeTelefono(nuevoTelefono, id)) {
      res.status(409).json({
        mensaje: "Ese teléfono ya está registrado.",
      });
      return;
    }

    try {
      await pool.query<ResultSetHeader>(
        `UPDATE clientes
         SET telefono = ?
         WHERE id = ? AND activo = TRUE
         AND contrasena_hash IS NOT NULL`,
        [nuevoTelefono, id]
      );
    } catch (error) {
      if ((error as { code?: string }).code === "ER_DUP_ENTRY") {
        res.status(409).json({
          mensaje: "Ese teléfono ya está registrado.",
        });
        return;
      }

      throw error;
    }

    const actualizado = await clientesRepository.obtenerPorId(id);

    if (!actualizado || !actualizado.activo ||
        actualizado.telefono !== nuevoTelefono) {
      res.status(409).json({
        mensaje: "No se pudo actualizar el teléfono.",
      });
      return;
    }

    res.json({
      mensaje: "Teléfono actualizado correctamente.",
      telefono: actualizado.telefono,
    });
  });