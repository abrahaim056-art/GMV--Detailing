import { timingSafeEqual } from "crypto";
import { PeticionAutenticada } from "../middleware/autenticacion";
import * as usuariosRepository from "../repositories/usuariosRepository";
import { cifrar, comparar } from "../utils/contrasenas";
import { ErrorHttp } from "../utils/errores";
import { asyncHandler } from "../utils/asyncHandler";
import { crearToken } from "../utils/token";
import { validarInicioSesion, validarRegistroEncargado } from "../utils/reglasUsuarios";

// Compara el código que escribió la persona con el del servidor.
function codigoCorrecto(recibido: string, esperado: string): boolean {
  const a = Buffer.from(recibido.trim());
  const b = Buffer.from(esperado.trim());
  return a.length === b.length && timingSafeEqual(a, b);
}

// POST /api/auth/registro
// Un encargado nuevo crea su propia cuenta. Para que cualquiera en internet no pueda
// hacerse administrador, se pide el código de registro que está en el .env (CODIGO_REGISTRO).
export const registrar = asyncHandler(async (req, res) => {
  const datos = req.body || {};

  const errores = validarRegistroEncargado(datos);
  if (errores.length > 0) {
    res.status(400).json({ mensaje: "Hay datos incorrectos.", errores: errores });
    return;
  }

  const codigoConfigurado = process.env.CODIGO_REGISTRO;
  if (!codigoConfigurado || codigoConfigurado.trim() === "") {
    throw new ErrorHttp(
      403,
      "El registro está desactivado: falta configurar CODIGO_REGISTRO en el archivo .env del servidor."
    );
  }
  if (!codigoCorrecto(datos.codigo, codigoConfigurado)) {
    throw new ErrorHttp(403, "El código de registro no es correcto.");
  }

  const nombre = datos.nombre.trim();
  const correo = datos.correo.trim().toLowerCase();

  if (await usuariosRepository.existeCorreo(correo)) {
    throw new ErrorHttp(409, "Ya existe una cuenta con ese correo.");
  }

  // La contraseña se guarda cifrada, nunca en texto normal.
  const contrasenaHash = await cifrar(datos.contrasena);
  const id = await usuariosRepository.crear({ nombre, correo, contrasenaHash });

  res.status(201).json({
    mensaje: "Cuenta creada. Ya puedes iniciar sesión.",
    usuario: { id: id, nombre: nombre, correo: correo, rol: "encargado" },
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