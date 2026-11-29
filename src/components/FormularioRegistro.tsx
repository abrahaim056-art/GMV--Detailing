import { FormEvent, useState } from "react";
import { useNavigate } from "react-router-dom";
import CampoTexto from "./CampoTexto";
import Boton from "./Boton";
import Mensaje from "./Mensaje";
import { iniciarSesion, registrarEncargado } from "../services/authApi";

interface FormularioRegistroProps {
  onIngresar: () => void;
}

interface Errores {
  nombre?: string;
  correo?: string;
  contrasena?: string;
  repetir?: string;
  codigo?: string;
}

function validar(
  nombre: string,
  correo: string,
  contrasena: string,
  repetir: string,
  codigo: string
): Errores {
  const nuevos: Errores = {};

  if (nombre.trim() === "") {
    nuevos.nombre = "Escribe tu nombre.";
  }

  if (correo.trim() === "") {
    nuevos.correo = "Escribe tu correo.";
  } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(correo.trim())) {
    nuevos.correo = "Escribe un correo válido. Ejemplo: nombre@correo.com";
  }

  if (contrasena.length < 6) {
    nuevos.contrasena = "La contraseña debe tener al menos 6 caracteres.";
  }

  if (repetir !== contrasena) {
    nuevos.repetir = "Las contraseñas no coinciden.";
  }

  if (codigo.trim() === "") {
    nuevos.codigo = "Escribe el código de registro.";
  }

  return nuevos;
}

// Formulario para que un encargado nuevo cree su cuenta y entre al panel.
function FormularioRegistro({ onIngresar }: FormularioRegistroProps) {
  const navigate = useNavigate();
  const [nombre, setNombre] = useState("");
  const [correo, setCorreo] = useState("");
  const [contrasena, setContrasena] = useState("");
  const [repetir, setRepetir] = useState("");
  const [codigo, setCodigo] = useState("");
  const [errores, setErrores] = useState<Errores>({});
  const [errorGeneral, setErrorGeneral] = useState("");
  const [cargando, setCargando] = useState(false);

  async function manejarEnvio(evento: FormEvent<HTMLFormElement>) {
    evento.preventDefault();
    setErrorGeneral("");

    const erroresEncontrados = validar(nombre, correo, contrasena, repetir, codigo);
    setErrores(erroresEncontrados);
    if (Object.keys(erroresEncontrados).length > 0) {
      return;
    }

    setCargando(true);
    try {
      await registrarEncargado({
        nombre: nombre.trim(),
        correo: correo.trim(),
        contrasena: contrasena,
        codigo: codigo.trim(),
      });

      // Cuenta creada: se inicia sesión con los mismos datos y se entra al panel.
      await iniciarSesion(correo.trim(), contrasena);
      onIngresar();
      navigate("/dashboard");
    } catch (error) {
      setCargando(false);
      if (error instanceof Error) {
        setErrorGeneral(error.message);
      } else {
        setErrorGeneral("No se pudo crear la cuenta.");
      }
    }
  }

  return (
    <form onSubmit={manejarEnvio} noValidate className="flex flex-col gap-4">
      <CampoTexto
        id="registro-nombre"
        etiqueta="Nombre"
        valor={nombre}
        onCambio={setNombre}
        error={errores.nombre}
      />
      <CampoTexto
        id="registro-correo"
        etiqueta="Correo electrónico"
        tipo="email"
        valor={correo}
        onCambio={setCorreo}
        error={errores.correo}
      />
      <CampoTexto
        id="registro-contrasena"
        etiqueta="Contraseña"
        tipo="password"
        valor={contrasena}
        onCambio={setContrasena}
        error={errores.contrasena}
        ayuda="Mínimo 6 caracteres."
      />
      <CampoTexto
        id="registro-repetir"
        etiqueta="Repetir contraseña"
        tipo="password"
        valor={repetir}
        onCambio={setRepetir}
        error={errores.repetir}
      />
      <CampoTexto
        id="registro-codigo"
        etiqueta="Código de registro"
        tipo="password"
        valor={codigo}
        onCambio={setCodigo}
        error={errores.codigo}
        ayuda="Te lo da el dueño del negocio. Sin el código no se puede crear la cuenta."
      />

      {errorGeneral && <Mensaje tipo="error" texto={errorGeneral} />}

      <Boton type="submit" disabled={cargando} anchoCompleto>
        {cargando ? "Creando cuenta..." : "Crear cuenta"}
      </Boton>
    </form>
  );
}

export default FormularioRegistro;