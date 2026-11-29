import { useCallback, useEffect, useState } from "react";
import { Navigate, Route, Routes } from "react-router-dom";
import {
  Cita,
  Cliente,
  DatosCliente,
  DatosServicio,
  EstadoCita,
  Servicio,
} from "./types";

import Layout from "./components/Layout";
import ConDatos, { EstadoCarga } from "./components/ConDatos";

import Login from "./pages/Login";
import Dashboard from "./pages/Dashboard";
import Agenda from "./pages/Agenda";
import NuevaCita from "./pages/NuevaCita";
import DetalleCita from "./pages/DetalleCita";
import ServicioExtraPagina from "./pages/Servicio_extra";
import ClientesPagina from "./pages/Clientes";

import { cerrarSesion } from "./services/authApi";

import {
  DatosNuevaCita,
  cambiarEstadoCita,
  crearCita,
  obtenerCitas,
} from "./services/citasApi";

import {
  crearCliente,
  editarCliente,
  eliminarCliente,
  obtenerClientes,
} from "./services/clientesApi";

import {
  crearServicio,
  editarServicio,
  obtenerServicios,
  quitarServicio,
} from "./services/serviciosApi";

function App() {
  const [sesion, setSesion] = useState(false);

  const [citas, setCitas] = useState<Cita[]>([]);
  const [servicios, setServicios] = useState<Servicio[]>([]);
  const [clientes, setClientes] = useState<Cliente[]>([]);

  const [estadoCarga, setEstadoCarga] =
    useState<EstadoCarga>("cargando");

  const [mensajeError, setMensajeError] = useState("");

  // ==========================================
  // CARGA INICIAL DE DATOS
  // ==========================================

  const cargarDatos = useCallback(async () => {
    setEstadoCarga("cargando");
    setMensajeError("");

    try {
      const [citasApi, serviciosApi, clientesApi] =
        await Promise.all([
          obtenerCitas(),
          obtenerServicios(),
          obtenerClientes(),
        ]);

      setCitas(citasApi);
      setServicios(serviciosApi);
      setClientes(clientesApi);

      setEstadoCarga("listo");

    } catch (error) {
      if (error instanceof Error) {
        setMensajeError(error.message);
      } else {
        setMensajeError(
          "No se pudieron cargar los datos."
        );
      }

      setEstadoCarga("error");
    }
  }, []);

  useEffect(() => {
    if (sesion) {
      cargarDatos();
    }
  }, [sesion, cargarDatos]);

  // ==========================================
  // ACTUALIZAR CLIENTES AUTOMÁTICAMENTE
  // ==========================================

  const actualizarClientes = useCallback(async () => {
    const clientesActualizados = await obtenerClientes();

    setClientes(clientesActualizados);
  }, []);

  // ==========================================
  // CERRAR SESIÓN
  // ==========================================

  function salir() {
    cerrarSesion();

    setCitas([]);
    setServicios([]);
    setClientes([]);
    setMensajeError("");
    setEstadoCarga("cargando");
    setSesion(false);
  }

  // ==========================================
  // GESTIÓN DE CITAS
  // ==========================================

  async function cambiarEstado(
    id: number,
    nuevoEstado: EstadoCita
  ) {
    const actualizada = await cambiarEstadoCita(
      id,
      nuevoEstado
    );

    setCitas((anteriores) =>
      anteriores.map((cita) =>
        cita.id === id ? actualizada : cita
      )
    );
  }

  async function agregarCita(datos: DatosNuevaCita) {
    await crearCita(datos);

    // Actualizar citas y clientes después de agendar.
    const [citasActualizadas, clientesActualizados] =
      await Promise.all([
        obtenerCitas(),
        obtenerClientes(),
      ]);

    setCitas(citasActualizadas);
    setClientes(clientesActualizados);
  }

  // ==========================================
  // GESTIÓN DE SERVICIOS
  // ==========================================

  async function agregarServicio(datos: DatosServicio) {
    await crearServicio(datos);

    setServicios(await obtenerServicios());
  }

  async function modificarServicio(
    id: string,
    datos: DatosServicio
  ) {
    await editarServicio(id, datos);

    setServicios(await obtenerServicios());
  }

  async function eliminarServicio(id: string) {
    await quitarServicio(id);

    setServicios(await obtenerServicios());
  }

  // ==========================================
  // GESTIÓN DE CLIENTES
  // ==========================================

  async function agregarCliente(datos: DatosCliente) {
    await crearCliente(datos);

    await actualizarClientes();
  }

  async function modificarCliente(
    id: number,
    datos: DatosCliente
  ) {
    await editarCliente(id, datos);

    await actualizarClientes();

    // Actualizar también las citas porque ahora
    // consultan los datos del cliente mediante JOIN.
    setCitas(await obtenerCitas());
  }

  async function quitarCliente(id: number) {
    await eliminarCliente(id);

    await actualizarClientes();
  }

  // ==========================================
  // ESTADOS DE CARGA
  // ==========================================

  function conDatos(pagina: JSX.Element) {
    return (
      <ConDatos
        estado={estadoCarga}
        mensajeError={mensajeError}
        onReintentar={cargarDatos}
      >
        {pagina}
      </ConDatos>
    );
  }

  // ==========================================
  // RUTAS DE LA APLICACIÓN
  // ==========================================

  return (
    <Routes>
      <Route
        path="/"
        element={
          <Login
            onIngresar={() => setSesion(true)}
          />
        }
      />

      <Route
        element={
          <Layout
            sesion={sesion}
            onSalir={salir}
          />
        }
      >
        <Route
          path="/dashboard"
          element={conDatos(
            <Dashboard citas={citas} />
          )}
        />

        <Route
          path="/citas"
          element={conDatos(
            <Agenda citas={citas} />
          )}
        />

        <Route
          path="/citas/nueva"
          element={conDatos(
            <NuevaCita
              citas={citas}
              servicios={servicios}
              onGuardar={agregarCita}
            />
          )}
        />

        <Route
          path="/citas/:id"
          element={conDatos(
            <DetalleCita
              citas={citas}
              onCambiarEstado={cambiarEstado}
            />
          )}
        />

        <Route
          path="/clientes"
          element={conDatos(
            <ClientesPagina
              clientes={clientes}
              onAgregar={agregarCliente}
              onEditar={modificarCliente}
              onEliminar={quitarCliente}
              onActualizar={actualizarClientes}
            />
          )}
        />

        <Route
          path="/servicios"
          element={conDatos(
            <ServicioExtraPagina
              servicios={servicios}
              onAgregar={agregarServicio}
              onEditar={modificarServicio}
              onQuitar={eliminarServicio}
            />
          )}
        />
      </Route>

      <Route
        path="*"
        element={<Navigate to="/" replace />}
      />
    </Routes>
  );
}

export default App;