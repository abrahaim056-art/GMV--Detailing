
import { EstadoCita, NuevaCita } from "../types/cita";

export const categoriasValidas: string[] = [
  "KIA",
  "Ford",
  "Chevrolet",
  "Subaru",
  "Mazda",
  "Volkswagen",
  "Honda",
  "Toyota",
  "Hyundai",
  "Tesla",
];

export const estadosValidos: string[] = [
  "Agendado",
  "Recibido",
  "En proceso",
  "Terminado",
  "Entregado",
  "No se presentó",
  "Cancelado",
];

// Validar que un texto no esté vacío.
function textoValido(valor: unknown): boolean {
  return typeof valor === "string" && valor.trim() !== "";
}

// Validar identificadores numéricos.
function idValido(valor: unknown): boolean {
  if (typeof valor !== "number" && typeof valor !== "string") {
    return false;
  }

  if (!/^\d+$/.test(String(valor))) {
    return false;
  }

  const id = Number(valor);

  return Number.isSafeInteger(id) && id > 0;
}

// Validar servicios seleccionados.
function validarServicios(servicios: unknown): string[] {
  if (!Array.isArray(servicios) || servicios.length === 0) {
    return ["Se necesita al menos un servicio."];
  }

  if (servicios.some((id) => !idValido(id))) {
    return ["Uno de los servicios no es válido."];
  }

  const ids = servicios.map(Number);

  if (new Set(ids).size !== ids.length) {
    return ["No puedes seleccionar servicios duplicados."];
  }

  return [];
}

// Validar fecha y hora.
function validarFechaHora(
  fecha: unknown,
  hora: unknown,
  impedirPasado = false
): string[] {
  const errores: string[] = [];

  if (
    typeof fecha !== "string" ||
    !/^\d{4}-\d{2}-\d{2}$/.test(fecha)
  ) {
    errores.push("La fecha debe tener el formato AAAA-MM-DD.");
  } else {
    const [anio, mes, dia] = fecha.split("-").map(Number);
    const fechaReal = new Date(Date.UTC(anio, mes - 1, dia));

    if (
      fechaReal.getUTCFullYear() !== anio ||
      fechaReal.getUTCMonth() !== mes - 1 ||
      fechaReal.getUTCDate() !== dia
    ) {
      errores.push("La fecha seleccionada no existe.");
    }
  }

  if (
    typeof hora !== "string" ||
    !/^([01]\d|2[0-3]):[0-5]\d$/.test(hora)
  ) {
    errores.push("La hora debe ser válida y tener el formato HH:MM.");
  }

  // Evitar reservaciones en el pasado.
  if (impedirPasado && errores.length === 0) {
    const partes = new Intl.DateTimeFormat("en-GB", {
      timeZone: "America/Cancun",
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
      hour: "2-digit",
      minute: "2-digit",
      hourCycle: "h23",
    }).formatToParts(new Date());

    const obtener = (tipo: string) =>
      partes.find((parte) => parte.type === tipo)?.value;

    const fechaActual =
      `${obtener("year")}-${obtener("month")}-${obtener("day")}`;

    const horaActual =
      `${obtener("hour")}:${obtener("minute")}`;

    if (`${fecha}T${hora}` <= `${fechaActual}T${horaActual}`) {
      errores.push("Selecciona una fecha y hora futuras.");
    }
  }

  return errores;
}

// Validar citas creadas por el encargado.
export function validarNuevaCita(
  datos: Partial<NuevaCita>
): string[] {
  const errores: string[] = [];

  if (!datos || typeof datos !== "object" || Array.isArray(datos)) {
    return ["Los datos de la cita no son válidos."];
  }

  if (!textoValido(datos.cliente)) {
    errores.push("Falta el nombre del cliente.");
  }

  if (
    !textoValido(datos.telefono) &&
    !textoValido(datos.correo)
  ) {
    errores.push("Se necesita un teléfono o un correo de contacto.");
  }

  if (
    (datos.telefono != null && typeof datos.telefono !== "string") ||
    (datos.correo != null && typeof datos.correo !== "string")
  ) {
    errores.push("Los datos de contacto no son válidos.");
  }

  if (!textoValido(datos.vehiculo)) {
    errores.push("Falta el vehículo.");
  }

  if (
    !datos.categoria ||
    !categoriasValidas.includes(datos.categoria)
  ) {
    errores.push("La categoría del vehículo no es válida.");
  }

  errores.push(
    ...validarServicios(datos.serviciosIds),
    ...validarFechaHora(datos.fecha, datos.hora)
  );

  return errores;
}

// Validar las transiciones de estados.
export function obtenerEstadosPermitidos(
  actual: EstadoCita
): EstadoCita[] {
  switch (actual) {
    case "Agendado":
      return ["Recibido", "No se presentó", "Cancelado"];

    case "Recibido":
      return ["En proceso"];

    case "En proceso":
      return ["Terminado"];

    case "Terminado":
      return ["Entregado"];

    default:
      return [];
  }
}

// Validar citas de clientes registrados.
export function validarCitaCliente(datos: {
  vehiculoId?: unknown;
  serviciosIds?: unknown;
  fecha?: unknown;
  hora?: unknown;
}): string[] {
  const errores: string[] = [];

  if (!datos || typeof datos !== "object" || Array.isArray(datos)) {
    return ["Los datos de la cita no son válidos."];
  }

  if (!idValido(datos.vehiculoId)) {
    errores.push("Elige uno de tus vehículos.");
  }

  errores.push(
    ...validarServicios(datos.serviciosIds),
    ...validarFechaHora(datos.fecha, datos.hora, true)
  );

  return errores;
}

// Validar citas de invitados.
export function validarCitaInvitado(datos: {
  cliente?: unknown;
  telefono?: unknown;
  correo?: unknown;
  vehiculo?: unknown;
  categoria?: unknown;
  serviciosIds?: unknown;
  fecha?: unknown;
  hora?: unknown;
}): string[] {
  const errores: string[] = [];

  if (!datos || typeof datos !== "object" || Array.isArray(datos)) {
    return ["Los datos de la cita no son válidos."];
  }

  if (
    typeof datos.cliente !== "string" ||
    datos.cliente.trim().length < 3 ||
    datos.cliente.trim().length > 100
  ) {
    errores.push("Ingresa un nombre válido.");
  }

  if (
    typeof datos.telefono !== "string" ||
    !/^\d{10}$/.test(datos.telefono.trim())
  ) {
    errores.push("El teléfono debe contener 10 dígitos.");
  }

  if (
    datos.correo != null &&
    (
      typeof datos.correo !== "string" ||
      datos.correo.length > 150 ||
      (
        datos.correo.trim() !== "" &&
        !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(datos.correo.trim())
      )
    )
  ) {
    errores.push("El correo electrónico no es válido.");
  }

  if (
    typeof datos.vehiculo !== "string" ||
    datos.vehiculo.trim().length < 3 ||
    datos.vehiculo.trim().length > 150
  ) {
    errores.push("Ingresa un vehículo válido.");
  }

  if (
    typeof datos.categoria !== "string" ||
    !categoriasValidas.includes(datos.categoria)
  ) {
    errores.push("Selecciona una marca válida.");
  }

  errores.push(
    ...validarServicios(datos.serviciosIds),
    ...validarFechaHora(datos.fecha, datos.hora, true)
  );

  return errores;
}
