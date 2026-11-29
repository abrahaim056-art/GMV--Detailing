import { PeticionAutenticada } from "../middleware/autenticacion";
import * as usuariosRepository from "../repositories/usuariosRepository";
import { comparar } from "../utils/contrasenas";
import { asyncHandler } from "../utils/asyncHandler";
import { crearToken } from "../utils/token";
import { validarInicioSesion } from "../utils/reglasUsuarios";

// El registro público de encargados no está permitido.
export const registrar = asyncHandler(async (_req, res) => {
  res.status(403).json({
    mensaje: "El registro público de encargados no está permitido.",
  });
});

// Inicio de sesión de encargados.
export const iniciarSesion = asyncHandler(async (req, res) => {
  const datos = req.body;

  const errores = validarInicioSesion(datos);

  if (errores.length > 0) {
    res.status(400).json({
      mensaje: "Hay datos incorrectos.",
      errores: errores,
    });
    return;
  }

  const correo = datos.correo.trim().toLowerCase();

  const usuarioConClave =
    await usuariosRepository.buscarPorCorreo(correo);

  // Verificar que exista el encargado.
  if (!usuarioConClave) {
    res.status(401).json({
      mensaje: "El correo o la contraseña no son correctos.",
    });
    return;
  }

  // Comparar la contraseña.
  const coincide = await comparar(
    datos.contrasena,
    usuarioConClave.contrasenaHash
  );

  if (!coincide) {
    res.status(401).json({
      mensaje: "El correo o la contraseña no son correctos.",
    });
    return;
  }

  // Generar el token del encargado.
  const token = crearToken({
    id: usuarioConClave.id,
    rol: "encargado",
  });

  // Enviar los datos sin incluir la contraseña.
  res.json({
    token: token,
    usuario: {
      id: usuarioConClave.id,
      nombre: usuarioConClave.nombre,
      correo: usuarioConClave.correo,
      activo: usuarioConClave.activo,
      rol: "encargado",
    },
  });
});

// Obtener el perfil del encargado autenticado.
export const obtenerPerfil =
  asyncHandler<PeticionAutenticada>(async (req, res) => {
    if (!req.usuario) {
      res.status(401).json({
        mensaje: "Necesitas iniciar sesión.",
      });
      return;
    }

    // Verificar que la sesión corresponda a un encargado.
    if (req.usuario.rol !== "encargado") {
      res.status(403).json({
        mensaje: "No tienes permisos para acceder.",
      });
      return;
    }

    const usuario =
      await usuariosRepository.buscarPorId(req.usuario.id);

    if (!usuario) {
      res.status(404).json({
        mensaje: "No encontramos tu cuenta.",
      });
      return;
    }

    res.json({
      id: usuario.id,
      nombre: usuario.nombre,
      correo: usuario.correo,
      activo: usuario.activo,
      rol: "encargado",
    });
  });