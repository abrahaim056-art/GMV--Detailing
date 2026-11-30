import { FormEvent, useState } from "react";
import { Link } from "react-router-dom";
import { Cita, CategoriaVehiculo, Servicio } from "../types";
import { marcas, sumarServicios } from "../data/servicios";
import { HOY, citaOcupaHorario, formatearFecha, horarios } from "../data/citas";
import { DatosNuevaCita } from "../services/citasApi";
import CampoTexto from "../components/CampoTexto";
import Boton from "../components/Boton";
import Mensaje from "../components/Mensaje";
import EnlaceDorado from "../components/EnlaceDorado";

interface NuevaCitaProps {
  citas: Cita[];
  servicios: Servicio[]; // catálogo que viene de la base de datos
  onGuardar: (datos: DatosNuevaCita) => Promise<void>;
}

// Opción "sin paquete": el cliente solo quiere uno o varios servicios sueltos.
const SOLO_INDIVIDUALES = "individual";

interface Errores {
  cliente?: string;
  contacto?: string;
  modelo?: string;
  marca?: string;
  servicio?: string;
  fecha?: string;
  hora?: string;
}

function NuevaCita({ citas, servicios, onGuardar }: NuevaCitaProps) {
  const [cliente, setCliente] = useState("");
  const [telefono, setTelefono] = useState("");
  const [correo, setCorreo] = useState("");
  const [marca, setMarca] = useState("");
  const [modelo, setModelo] = useState("");
  const [servicioElegido, setServicioElegido] = useState("");
  const [extrasElegidos, setExtrasElegidos] = useState<string[]>([]);
  const [fecha, setFecha] = useState(HOY);
  const [hora, setHora] = useState("");
  const [errores, setErrores] = useState<Errores>({});
  const [guardada, setGuardada] = useState(false);
  const [guardando, setGuardando] = useState(false);
  const [errorApi, setErrorApi] = useState("");

  // El catálogo se separa en paquetes y servicios sueltos.
  const paquetes = servicios.filter((servicio) => servicio.tipo === "paquete");
  const extras = servicios.filter((servicio) => servicio.tipo === "extra");

  const esIndividual = servicioElegido === SOLO_INDIVIDUALES;
  const paqueteElegido = paquetes.find((paquete) => paquete.id === servicioElegido);
  // Solo cuenta los servicios sueltos que siguen existiendo en el catálogo.
  const extrasSeleccionados = extras.filter((extra) => extrasElegidos.includes(extra.id));

  // Regla de negocio 1: un horario está ocupado si otra cita vigente lo usa ese día.
  function horarioOcupado(horario: string): boolean {
    for (const cita of citas) {
      if (cita.fecha === fecha && cita.hora === horario && citaOcupaHorario(cita)) {
        return true;
      }
    }
    return false;
  }

  // Marca o desmarca un servicio suelto.
  function alternarExtra(id: string) {
    if (extrasElegidos.includes(id)) {
      setExtrasElegidos(extrasElegidos.filter((e) => e !== id));
    } else {
      setExtrasElegidos([...extrasElegidos, id]);
    }
  }

  function validar(): Errores {
    const nuevosErrores: Errores = {};

    if (cliente.trim() === "") {
      nuevosErrores.cliente = "Escribe el nombre del cliente.";
    }

    // Regla 4: se necesita al menos un dato de contacto.
    if (telefono.trim() === "" && correo.trim() === "") {
      nuevosErrores.contacto = "Escribe un teléfono o un correo para poder avisar al cliente.";
    }

    // Regla 2: marca del catálogo y un servicio.
    if (marca === "") {
      nuevosErrores.marca = "Selecciona la marca del vehículo en el catálogo.";
    }
    if (modelo.trim() === "") {
      nuevosErrores.modelo = "Escribe el modelo y el año del vehículo.";
    }
    if (servicioElegido === "") {
      nuevosErrores.servicio = "Selecciona un servicio.";
    } else if (esIndividual && extrasSeleccionados.length === 0) {
      nuevosErrores.servicio = "Marca al menos un servicio individual.";
    } else if (!esIndividual && !paqueteElegido) {
      nuevosErrores.servicio = "Ese servicio ya no está disponible. Elige otro.";
    }

    if (fecha === "") {
      nuevosErrores.fecha = "Selecciona una fecha.";
    }
    if (hora === "") {
      nuevosErrores.hora = "Selecciona un horario.";
    }

    // Regla 1: no se puede usar un horario que ya está ocupado.
    if (fecha !== "" && hora !== "" && horarioOcupado(hora)) {
      nuevosErrores.hora = "Ese horario ya está ocupado. Elige otro.";
    }

    return nuevosErrores;
  }

  function limpiarFormulario() {
    setCliente("");
    setTelefono("");
    setCorreo("");
    setMarca("");
    setModelo("");
    setServicioElegido("");
    setExtrasElegidos([]);
    setFecha(HOY);
    setHora("");
  }

  async function manejarEnvio(evento: FormEvent<HTMLFormElement>) {
    evento.preventDefault();
    setGuardada(false);
    setErrorApi("");

    const erroresEncontrados = validar();
    setErrores(erroresEncontrados);

    if (Object.keys(erroresEncontrados).length > 0) {
      return;
    }

    // El paquete (si hay) y los servicios sueltos se mandan juntos en serviciosIds.
    const idsServicios: string[] = [];
    if (!esIndividual) {
      idsServicios.push(servicioElegido);
    }
    for (const extra of extrasSeleccionados) {
      idsServicios.push(extra.id);
    }

    const datos: DatosNuevaCita = {
      cliente: cliente.trim(),
      telefono: telefono.trim(),
      correo: correo.trim(),
      vehiculo: marca + " " + modelo.trim(),
      categoria: marca as CategoriaVehiculo,
      serviciosIds: idsServicios,
      fecha: fecha,
      hora: hora,
    };

    // La cita se guarda en la API (POST /api/citas). El éxito solo se muestra si respondió bien.
    setGuardando(true);
    try {
      await onGuardar(datos);
      limpiarFormulario();
      setGuardada(true);
    } catch (error) {
      if (error instanceof Error) {
        setErrorApi(error.message);
      } else {
        setErrorApi("No se pudo guardar la cita.");
      }
    }
    setGuardando(false);
  }

  const cantidadErrores = Object.keys(errores).length;

  // Totales: el paquete elegido (si hay) más los servicios sueltos marcados.
  const elegidos: Servicio[] = [];
  if (paqueteElegido) {
    elegidos.push(paqueteElegido);
  }
  for (const extra of extrasSeleccionados) {
    elegidos.push(extra);
  }
  const totales = sumarServicios(elegidos);
  const totalCita = totales.precio;

  let textoServicio = "—";
  if (esIndividual) {
    textoServicio = "Solo servicios individuales";
  } else if (paqueteElegido) {
    textoServicio = paqueteElegido.nombre;
  }
  const textoVehiculo = marca === "" && modelo.trim() === "" ? "—" : (marca + " " + modelo).trim();
  const textoFecha = hora === "" ? "—" : formatearFecha(fecha) + " · " + hora;
  // Duración aproximada: paquete (si hay) + minutos de los servicios sueltos marcados.
  const textoDuracion = totales.minutos === 0 ? "—" : "aprox. " + totales.minutos + " min";

  return (
    <div className="flex flex-col gap-4">
      <div>
        <h1 className="text-3xl font-extrabold text-gmv-negro">Registrar cita nueva</h1>
        <p className="text-gmv-gris">
          Usa este formulario para citas que llegan por llamada, WhatsApp o en el local.
        </p>
      </div>

      {guardada && (
        <div className="flex flex-col items-start gap-2">
          <Mensaje tipo="exito" texto="La cita se guardó con estado Agendado." />
          <EnlaceDorado to="/citas">Ir a la agenda</EnlaceDorado>
        </div>
      )}

      {errorApi && <Mensaje tipo="error" texto={errorApi} />}

      {cantidadErrores > 0 && (
        <Mensaje
          tipo="error"
          texto={"El formulario tiene " + cantidadErrores + " campo(s) por corregir."}
        />
      )}

      <div className="grid items-start gap-6 lg:grid-cols-[1fr_330px]">
        <form
          onSubmit={manejarEnvio}
          noValidate
          className="flex flex-col gap-5 rounded-2xl border border-gmv-borde bg-white p-6"
        >
          <div className="grid grid-cols-1 gap-5 sm:grid-cols-2">
            <CampoTexto
              id="cliente"
              etiqueta="Nombre del cliente"
              valor={cliente}
              onCambio={setCliente}
              error={errores.cliente}
            />
            <CampoTexto
              id="telefono"
              etiqueta="Teléfono"
              tipo="tel"
              valor={telefono}
              onCambio={setTelefono}
              error={errores.contacto}
            />
          </div>

          <CampoTexto
            id="correo-cliente"
            etiqueta="Correo del cliente"
            tipo="email"
            valor={correo}
            onCambio={setCorreo}
            ayuda="Escribe teléfono o correo. Con uno basta."
          />

          {/* Servicio: se elige uno de los 3 tipos */}
          <fieldset>
            <legend className="mb-1.5 text-sm font-semibold">
              Servicio <span className="font-normal text-gray-500">(elige uno)</span>
            </legend>
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
              {paquetes.map((servicio, indice) => {
                const elegido = servicioElegido === servicio.id;
                const oscuro = indice === paquetes.length - 1 && paquetes.length > 1; // el último paquete es negro

                let borde = "border-gmv-borde";
                if (oscuro) borde = "border-gmv-negro";
                if (elegido) borde = "border-gmv-dorado";

                return (
                  <label
                    key={servicio.id}
                    htmlFor={"servicio-" + servicio.id}
                    className={
                      "cursor-pointer rounded-2xl border-2 p-4 focus-within:ring-2 focus-within:ring-gmv-dorado " +
                      borde +
                      (oscuro ? " bg-gmv-negro text-white" : " bg-white")
                    }
                  >
                    <input
                      id={"servicio-" + servicio.id}
                      type="radio"
                      name="servicio"
                      checked={elegido}
                      onChange={() => setServicioElegido(servicio.id)}
                      className="sr-only"
                    />
                    <span className="block text-sm font-bold">{servicio.nombre}</span>
                    <span
                      className={
                        "my-2 block min-h-9 text-xs " + (oscuro ? "text-gray-300" : "text-gmv-gris")
                      }
                    >
                      {servicio.descripcion}
                    </span>
                    <span className={"font-extrabold " + (oscuro ? "text-gmv-acento" : "")}>
                      {servicio.minutos} min · ${servicio.precio}
                    </span>
                  </label>
                );
              })}
            </div>

            {/* Sin paquete: solo servicios sueltos */}
            <label
              htmlFor="servicio-individual"
              className={
                "mt-3 block cursor-pointer rounded-2xl border-2 border-dashed p-4 focus-within:ring-2 focus-within:ring-gmv-dorado " +
                (esIndividual ? "border-gmv-dorado bg-gmv-dorado/10" : "border-gray-300 bg-white")
              }
            >
              <input
                id="servicio-individual"
                type="radio"
                name="servicio"
                checked={esIndividual}
                onChange={() => setServicioElegido(SOLO_INDIVIDUALES)}
                className="sr-only"
              />
              <span className="block text-sm font-bold">Solo servicios individuales</span>
              <span className="block text-xs text-gmv-gris">
                Sin paquete: el cliente solo quiere uno o varios servicios sueltos, como aspirado o pintado.
              </span>
            </label>

            {errores.servicio && (
              <p className="mt-1 text-sm font-semibold text-gmv-rojo">{errores.servicio}</p>
            )}
          </fieldset>

          {/* Servicios extra: aparecen al elegir un servicio */}
          {servicioElegido !== "" && (
            <fieldset>
              <legend className="mb-1.5 text-sm font-semibold">
                {esIndividual ? "Servicios individuales" : "Servicios extra"}{" "}
                <span className="font-normal text-gray-500">
                  {esIndividual ? "(elige uno o más)" : "(opcional)"}
                </span>
              </legend>

              {extras.length === 0 ? (
                <p className="text-sm text-gmv-gris">
                  No hay servicios extra disponibles.{" "}
                  <Link
                    to="/servicios"
                    className="border-b-2 border-gmv-dorado font-bold text-gmv-negro focus:outline-none focus-visible:ring-2 focus-visible:ring-gmv-dorado"
                  >
                    Agrégalos en Servicios
                  </Link>
                </p>
              ) : (
                <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
                  {extras.map((extra) => {
                    const elegido = extrasElegidos.includes(extra.id);
                    return (
                      <label
                        key={extra.id}
                        htmlFor={"extra-" + extra.id}
                        className={
                          "flex cursor-pointer items-center justify-between gap-3 rounded-xl border-2 px-4 py-3 text-sm focus-within:ring-2 focus-within:ring-gmv-dorado " +
                          (elegido ? "border-gmv-dorado bg-gmv-dorado/10" : "border-gmv-borde bg-white")
                        }
                      >
                        <span className="flex items-center gap-3">
                          <input
                            id={"extra-" + extra.id}
                            type="checkbox"
                            checked={elegido}
                            onChange={() => alternarExtra(extra.id)}
                            className="h-4 w-4 accent-gmv-dorado"
                          />
                          <span className="font-semibold">{extra.nombre}</span>
                        </span>
                        <span className="text-right">
                          <span className="block font-extrabold">+${extra.precio}</span>
                          <span className="block text-xs text-gmv-gris">~{extra.minutos} min</span>
                        </span>
                      </label>
                    );
                  })}
                </div>
              )}
            </fieldset>
          )}

          {/* Catálogo de vehículos */}
          <fieldset>
            <legend className="mb-1.5 text-sm font-semibold">Catálogo de vehículos</legend>
            <div className="flex flex-wrap gap-2">
              {marcas.map((nombre) => {
                const elegida = marca === nombre;
                return (
                  <label
                    key={nombre}
                    htmlFor={"marca-" + nombre}
                    className={
                      "cursor-pointer rounded-full border-[1.5px] px-4 py-2 text-sm focus-within:ring-2 focus-within:ring-gmv-dorado " +
                      (elegida
                        ? "border-gmv-dorado bg-gmv-dorado font-bold text-white"
                        : "border-gray-300 bg-white")
                    }
                  >
                    <input
                      id={"marca-" + nombre}
                      type="radio"
                      name="marca"
                      checked={elegida}
                      onChange={() => setMarca(nombre)}
                      className="sr-only"
                    />
                    {nombre}
                  </label>
                );
              })}
            </div>
            {errores.marca && (
              <p className="mt-1 text-sm font-semibold text-gmv-rojo">{errores.marca}</p>
            )}
          </fieldset>

          <CampoTexto
            id="modelo"
            etiqueta="Modelo y año"
            valor={modelo}
            onCambio={setModelo}
            error={errores.modelo}
            marcador="Hilux 2019"
          />

          <div className="grid grid-cols-1 gap-5 sm:grid-cols-[1fr_2fr]">
            <CampoTexto
              id="fecha"
              etiqueta="Fecha"
              tipo="date"
              valor={fecha}
              onCambio={setFecha}
              error={errores.fecha}
            />

            <fieldset>
              <legend className="mb-1.5 text-sm font-semibold">Horario</legend>
              <div className="flex flex-wrap gap-2">
                {horarios.map((horario) => {
                  const ocupado = horarioOcupado(horario);
                  const elegido = hora === horario;

                  let colores = "cursor-pointer border-gray-300 bg-white";
                  if (elegido) colores = "cursor-pointer border-gmv-dorado bg-gmv-dorado font-bold text-white";
                  if (ocupado)
                    colores = "cursor-not-allowed border-dashed border-gray-300 bg-gray-100 text-gray-400";

                  return (
                    <label
                      key={horario}
                      htmlFor={"hora-" + horario}
                      className={
                        "rounded-full border-[1.5px] px-4 py-2 text-sm focus-within:ring-2 focus-within:ring-gmv-dorado " +
                        colores
                      }
                    >
                      <input
                        id={"hora-" + horario}
                        type="radio"
                        name="hora"
                        checked={elegido}
                        disabled={ocupado}
                        onChange={() => setHora(horario)}
                        className="sr-only"
                      />
                      {horario}
                      {ocupado && " · Ocupado"}
                    </label>
                  );
                })}
              </div>
              {errores.hora && (
                <p className="mt-1 text-sm font-semibold text-gmv-rojo">{errores.hora}</p>
              )}
            </fieldset>
          </div>

          <div className="flex flex-wrap gap-3">
            <Boton type="submit" disabled={guardando}>
              {guardando ? "Guardando..." : "Guardar cita"}
            </Boton>
            <Link
              to="/citas"
              className="rounded-xl border-2 border-gray-300 bg-white px-5 py-3 text-sm font-bold text-gmv-negro hover:bg-gray-50 focus:outline-none focus-visible:ring-2 focus-visible:ring-offset-2 focus-visible:ring-gmv-dorado"
            >
              Cancelar y volver a la agenda
            </Link>
          </div>
        </form>

        {/* Resumen de la cita (tarjeta negra) */}
        <aside aria-label="Resumen de la cita" className="rounded-2xl bg-gmv-negro p-6 text-white">
          <h2 className="mb-3 font-bold text-gmv-acento">Resumen de la cita</h2>
          <dl className="flex flex-col gap-2 text-sm">
            <div>
              <dt className="text-gray-400">Servicio</dt>
              <dd className="font-bold">{textoServicio}</dd>
            </div>
            {extrasSeleccionados.length > 0 && (
              <div>
                <dt className="text-gray-400">
                  {esIndividual ? "Servicios individuales" : "Extras"}
                </dt>
                {extrasSeleccionados.map((extra) => (
                  <dd key={extra.id} className="flex justify-between font-bold">
                    <span>{extra.nombre}</span>
                    <span>
                      +${extra.precio} · {extra.minutos} min
                    </span>
                  </dd>
                ))}
              </div>
            )}
            <div>
              <dt className="text-gray-400">Vehículo</dt>
              <dd className="font-bold">{textoVehiculo}</dd>
            </div>
            <div>
              <dt className="text-gray-400">Fecha y hora</dt>
              <dd className="font-bold">{textoFecha}</dd>
            </div>
            <div>
              <dt className="text-gray-400">Duración</dt>
              <dd className="font-bold">{textoDuracion}</dd>
            </div>
          </dl>
          <div className="mt-4 flex items-baseline justify-between border-t border-gray-700 pt-4">
            <span className="text-gray-400">Total</span>
            <span className="text-3xl font-extrabold text-gmv-acento">${totalCita}</span>
          </div>
        </aside>
      </div>
    </div>
  );
}

export default NuevaCita;