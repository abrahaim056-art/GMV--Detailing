import { PeticionAutenticada } from "../middleware/autenticacion";
import * as citasRepository from "../repositories/citasRepository";
import * as notificacionesRepository from "../repositories/notificacionesRepository";
import * as serviciosRepository from "../repositories/serviciosRepository";
import * as clientesRepository from "../repositories/clientesRepository";
import * as vehiculosRepository from "../repositories/vehiculosRepository";
import { DatosCitaNueva, EstadoCita } from "../types/cita";
import { asyncHandler } from "../utils/asyncHandler";
import { obtenerMensajeEstado } from "../utils/mensajes";
import {
  estadosValidos,
  obtenerEstadosPermitidos,
  validarCitaCliente,
  validarNuevaCita,
  validarCitaInvitado,
} from "../utils/reglasCitas";

// Listar citas.
export const listarCitas = asyncHandler<PeticionAutenticada>(
  async (req, res) => {
    const usuario = req.usuario;

    if (!usuario) {
      res.status(401).json({
        mensaje: "Necesitas iniciar sesión.",
      });
      return;
    }

    const fecha =
      typeof req.query.fecha === "string"
        ? req.query.fecha
        : undefined;

    const estado =
      typeof req.query.estado === "string"
        ? req.query.estado
        : undefined;

    const usuarioId =
      usuario.rol === "cliente"
        ? usuario.id
        : undefined;

    const citas = await citasRepository.obtenerTodas({
      fecha,
      estado,
      usuarioId,
    });

    res.json(citas);
  }
);

// Obtener una cita por ID.
export const obtenerCita = asyncHandler<PeticionAutenticada>(
  async (req, res) => {
    const usuario = req.usuario;

    if (!usuario) {
      res.status(401).json({
        mensaje: "Necesitas iniciar sesión.",
      });
      return;
    }

    const id = Number(req.params.id);
    const cita = await citasRepository.obtenerPorId(id);

    if (
      !cita ||
      (usuario.rol === "cliente" &&
        cita.usuarioId !== usuario.id)
    ) {
      res.status(404).json({
        mensaje: "No encontramos esa cita.",
      });
      return;
    }

    res.json(cita);
  }
);

// Crear una cita.
export const crearCita = asyncHandler<PeticionAutenticada>(
  async (req, res) => {
    const usuario = req.usuario;

    if (!usuario) {
      res.status(401).json({
        mensaje: "Necesitas iniciar sesión.",
      });
      return;
    }

    const datos = req.body;
    console.log("Fecha recibida:", datos.fecha);
    console.log("Hora recibida:", datos.hora);
    let datosCita: DatosCitaNueva;

    if (usuario.rol === "cliente") {
      const errores = validarCitaCliente(datos);

      if (errores.length > 0) {
        res.status(400).json({
          mensaje: "Hay datos incorrectos.",
          errores,
        });
        return;
      }

      const vehiculo =
        await vehiculosRepository.obtenerPorId(
          Number(datos.vehiculoId)
        );

      if (!vehiculo || vehiculo.clienteId !== usuario.id) {
        res.status(400).json({
          mensaje: "Elige uno de tus vehículos.",
        });
        return;
      }

      const perfil =
        await clientesRepository.obtenerPorId(usuario.id);

      if (!perfil || !perfil.activo) {
        res.status(401).json({
          mensaje: "No encontramos tu cuenta o está desactivada.",
        });
        return;
      }

      datosCita = {
        usuarioId: usuario.id,
        cliente: perfil.nombre,
        telefono: perfil.telefono,
        correo: perfil.correo,
        vehiculoId: vehiculo.id,
        vehiculo: vehiculo.descripcion,
        categoria: vehiculo.categoria,
        serviciosIds: datos.serviciosIds,
        fecha: datos.fecha,
        hora: datos.hora,
      };
    } else if (usuario.rol === "encargado") {
      const errores = validarNuevaCita(datos);

      if (errores.length > 0) {
        res.status(400).json({
          mensaje: "Hay datos incorrectos.",
          errores,
        });
        return;
      }

      datosCita = {
        usuarioId: null,
        cliente: datos.cliente.trim(),
        telefono: (datos.telefono || "").trim(),
        correo: (datos.correo || "").trim().toLowerCase(),
        vehiculoId: null,
        vehiculo: datos.vehiculo.trim(),
        categoria: datos.categoria,
        serviciosIds: datos.serviciosIds,
        fecha: datos.fecha,
        hora: datos.hora,
      };
    } else {
      res.status(403).json({
        mensaje: "No tienes permisos para crear citas.",
      });
      return;
    }

    // Validar los servicios seleccionados.
    const servicios = await serviciosRepository.obtenerTodos();

    for (const idServicio of datosCita.serviciosIds) {
      const existe = servicios.some(
        (servicio) => String(servicio.id) === String(idServicio)
      );

      if (!existe) {
        res.status(400).json({
          mensaje: "El servicio " + idServicio + " no existe.",
        });
        return;
      }
    }

    // Comprobar la disponibilidad del horario.
    const ocupado = await citasRepository.existeCitaEnHorario(
      datosCita.fecha,
      datosCita.hora
    );

    if (ocupado) {
      res.status(409).json({
        mensaje: "Ese horario ya está ocupado.",
      });
      return;
    }

    // El repositorio busca o registra al cliente y vehículo.
    const idNuevo = await citasRepository.crear(datosCita);

    const citaCreada =
      await citasRepository.obtenerPorId(idNuevo);

    if (!citaCreada) {
      res.status(500).json({
        mensaje: "No se pudo recuperar la cita creada.",
      });
      return;
    }

    // Generar notificación para el cliente.
    if (citaCreada.usuarioId !== null) {
      await notificacionesRepository.crear(
        citaCreada.usuarioId,
        idNuevo,
        "Tu cita del " +
          datosCita.fecha +
          " a las " +
          datosCita.hora +
          " quedó agendada."
      );
    }

    res.status(201).json(citaCreada);
  }
);
// Crear una cita sin iniciar sesión.
export const crearCitaInvitado = asyncHandler(async (req, res) => {
  const datos = req.body ?? {};
  const errores = validarCitaInvitado(datos);

  if (errores.length > 0) {
    res.status(400).json({
      mensaje: "Hay datos incorrectos.",
      errores,
    });
    return;
  }

  const datosCita: DatosCitaNueva = {
    usuarioId: null,
    cliente: datos.cliente.trim(),
    telefono: datos.telefono.trim(),
    correo: (datos.correo || "").trim().toLowerCase(),
    vehiculoId: null,
    vehiculo: datos.vehiculo.trim(),
    categoria: datos.categoria,
    serviciosIds: datos.serviciosIds,
    fecha: datos.fecha,
    hora: datos.hora,
  };

  // Validar los servicios seleccionados.
  const servicios = await serviciosRepository.obtenerTodos();

  const serviciosValidos = datosCita.serviciosIds.every((id) =>
    servicios.some(
      (servicio) =>
        String(servicio.id) === String(id) && servicio.activo
    )
  );

  if (!serviciosValidos) {
    res.status(400).json({
      mensaje: "Uno de los servicios no está disponible.",
    });
    return;
  }

  // Comprobar la disponibilidad del horario.
  const ocupado = await citasRepository.existeCitaEnHorario(
    datosCita.fecha,
    datosCita.hora
  );

  if (ocupado) {
    res.status(409).json({
      mensaje: "Ese horario ya está ocupado.",
    });
    return;
  }

  // Registrar la reservación del invitado.
  let idNuevo: number;

try {
  idNuevo = await citasRepository.crearInvitado(datosCita);
} catch (error) {
  if ((error as { code?: string }).code === "ER_DUP_ENTRY") {
    res.status(409).json({
      mensaje:
        "Existe un conflicto con los datos proporcionados. " +
        "Puedes iniciar sesión o intentar reservar sin correo.",
    });
    return;
  }

  throw error;
}

  res.status(201).json({
    mensaje: "Tu cita quedó agendada correctamente.",
    id: idNuevo,
    fecha: datosCita.fecha,
    hora: datosCita.hora,
    estado: "Agendado",
  });
});
// Cambiar el estado de una cita.
export const cambiarEstadoCita =
  asyncHandler<PeticionAutenticada>(async (req, res) => {
    const usuario = req.usuario;

    if (!usuario) {
      res.status(401).json({
        mensaje: "Necesitas iniciar sesión.",
      });
      return;
    }

    const id = Number(req.params.id);
    const nuevoEstado = req.body.estado;

    if (!estadosValidos.includes(nuevoEstado)) {
      res.status(400).json({
        mensaje: "El estado no es válido.",
      });
      return;
    }

    const cita = await citasRepository.obtenerPorId(id);

    if (!cita) {
      res.status(404).json({
        mensaje: "No encontramos esa cita.",
      });
      return;
    }

    // Los clientes únicamente pueden cancelar sus citas.
    if (usuario.rol === "cliente") {
      if (cita.usuarioId !== usuario.id) {
        res.status(404).json({
          mensaje: "No encontramos esa cita.",
        });
        return;
      }

      if (nuevoEstado !== "Cancelado") {
        res.status(403).json({
          mensaje: "Como cliente solo puedes cancelar tu cita.",
        });
        return;
      }
    }

    // Validar el flujo de los estados.
    const permitidos = obtenerEstadosPermitidos(cita.estado);

    if (!permitidos.includes(nuevoEstado as EstadoCita)) {
      res.status(409).json({
        mensaje:
          'No se puede pasar de "' +
          cita.estado +
          '" a "' +
          nuevoEstado +
          '".',
      });
      return;
    }

    // Actualizar el estado y guardar el historial.
    await citasRepository.cambiarEstado(
      id,
      nuevoEstado as EstadoCita
    );

    // Crear la notificación del cambio.
    if (cita.usuarioId !== null) {
      await notificacionesRepository.crear(
        cita.usuarioId,
        cita.id,
        obtenerMensajeEstado(nuevoEstado as EstadoCita)
      );
    }

    const citaActualizada =
      await citasRepository.obtenerPorId(id);

    res.json(citaActualizada);
  });