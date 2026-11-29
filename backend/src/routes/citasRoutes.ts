import { Router } from "express";
import {
  cambiarEstadoCita,
  crearCita,
  listarCitas,
  obtenerCita,
} from "../controllers/citasController";
import { requerirSesion } from "../middleware/autenticacion";

const router = Router();

router.use(requerirSesion);

router.get("/", listarCitas);
router.get("/:id", obtenerCita);
router.post("/", crearCita);
router.patch("/:id/estado", cambiarEstadoCita);

export default router;