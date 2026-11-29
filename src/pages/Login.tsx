import { FormEvent, useState } from "react";
import { useNavigate } from "react-router-dom";
import CampoTexto from "../components/CampoTexto";
import Boton from "../components/Boton";
import Mensaje from "../components/Mensaje";
import Logo from "../components/Logo";
import FormularioRegistro from "../components/FormularioRegistro";
import { cerrarSesion, iniciarSesion } from "../services/authApi";
 
interface LoginProps {
  onIngresar: () => void;
}
 
 
function Login({ onIngresar }: LoginProps) {
  const navigate = useNavigate();
  const [correo, setCorreo] = useState("");
  const [contrasena, setContrasena] = useState("");
  const [errorCorreo, setErrorCorreo] = useState("");
  const [errorContrasena, setErrorContrasena] = useState("");
  const [errorGeneral, setErrorGeneral] = useState("");
  const [cargando, setCargando] = useState(false);
  // "entrar" = inicio de sesión, "registro" = crear cuenta nueva
  const [modo, setModo] = useState<"entrar" | "registro">("entrar");
 
  async function manejarEnvio(evento: FormEvent<HTMLFormElement>) {
    evento.preventDefault();
    setErrorCorreo("");
    setErrorContrasena("");
    setErrorGeneral("");

    let hayErrores = false;

    if (correo.trim() === "") {
      setErrorCorreo("Escribe tu correo.");
      hayErrores = true;
    }
    if (contrasena.trim() === "") {
      setErrorContrasena("Escribe tu contraseña.");
      hayErrores = true;
    }
    if (hayErrores) {
      return;
    }

    // Se inicia sesión en la API (POST /api/auth/iniciar-sesion).
    setCargando(true);
    try {
      const usuario = await iniciarSesion(correo.trim(), contrasena);

      if (usuario.rol !== "encargado") {
        cerrarSesion();
        setErrorGeneral("Esta cuenta no tiene acceso al panel del encargado.");
        setCargando(false);
        return;
      }

      onIngresar();
      navigate("/dashboard");
    } catch (error) {
      setCargando(false);
      if (error instanceof Error) {
        setErrorGeneral(error.message);
      } else {
        setErrorGeneral("No se pudo iniciar sesión.");
      }
    }
  }

  return (
    <main className="flex min-h-screen flex-col items-center justify-center bg-gmv-negro px-4 py-10">
      <div className="mb-6 flex flex-col items-center text-white">
        <Logo tamano={64} />
        <p className="mt-2 text-sm text-gray-400">Tu auto, como nuevo</p>
      </div>
 
      <div className="w-full max-w-md rounded-3xl bg-white p-8">
        <h1 className="text-2xl font-extrabold text-gmv-negro">GMV Detailing Services</h1>
        <p className="mb-6 mt-1 text-sm text-gmv-gris">
          {modo === "entrar"
            ? "Panel para el encargado del negocio."
            : "Crea tu cuenta de encargado para entrar al panel."}
        </p>
 
        {modo === "registro" && <FormularioRegistro onIngresar={onIngresar} />}
 
        {modo === "entrar" && (
        <form onSubmit={manejarEnvio} noValidate className="flex flex-col gap-4">
          <CampoTexto
            id="correo"
            etiqueta="Correo electrónico"
            tipo="email"
            valor={correo}
            onCambio={setCorreo}
            error={errorCorreo}
          />
          <CampoTexto
            id="contrasena"
            etiqueta="Contraseña"
            tipo="password"
            valor={contrasena}
            onCambio={setContrasena}
            error={errorContrasena}
          />
 
          {errorGeneral && <Mensaje tipo="error" texto={errorGeneral} />}
 
          <Boton type="submit" disabled={cargando} anchoCompleto>
            {cargando ? "Ingresando..." : "Ingresar al panel"}
          </Boton>
        </form>
        )}
 
        <p className="mt-5 text-center text-sm text-gmv-gris">
          {modo === "entrar" ? "¿Aún no tienes cuenta? " : "¿Ya tienes cuenta? "}
          <button
            type="button"
            onClick={() => setModo(modo === "entrar" ? "registro" : "entrar")}
            className="font-bold text-gmv-negro underline decoration-gmv-dorado decoration-2 underline-offset-4 focus:outline-none focus-visible:ring-2 focus-visible:ring-gmv-dorado"
          >
            {modo === "entrar" ? "Regístrate" : "Inicia sesión"}
          </button>
        </p>
      </div>
    </main>
  );
}
 
export default Login;