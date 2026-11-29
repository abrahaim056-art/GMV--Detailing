import { Router } from "express";

import {
  iniciarSesion,
  obtenerPerfil,
  registrar,
} from "../controllers/authController";

import {
  registrarCliente,
  iniciarSesionCliente,
  obtenerPerfilCliente,
} from "../controllers/authClientesController";

import {
  requerirSesion,
  requerirRol,
} from "../middleware/autenticacion";

const router = Router();

// ==========================================
// AUTENTICACIÓN DE ENCARGADOS - WEB
// ==========================================

router.post("/registro", registrar);

router.post("/iniciar-sesion", iniciarSesion);

router.get(
  "/yo",
  requerirSesion,
  requerirRol("encargado"),
  obtenerPerfil
);

// ==========================================
// AUTENTICACIÓN DE CLIENTES - MÓVIL
// ==========================================

router.post(
  "/clientes/registro",
  registrarCliente
);

router.post(
  "/clientes/iniciar-sesion",
  iniciarSesionCliente
);

router.get(
  "/clientes/yo",
  requerirSesion,
  requerirRol("cliente"),
  obtenerPerfilCliente
);

export default router;