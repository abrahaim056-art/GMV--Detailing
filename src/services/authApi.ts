import { guardarToken, pedir } from "./apiBase";

export interface UsuarioSesion {
  id: number;
  nombre: string;
  telefono: string;
  correo: string;
  rol: "cliente" | "encargado";
}

interface RespuestaSesion {
  token: string;
  usuario: UsuarioSesion;
}

export async function iniciarSesion(correo: string, contrasena: string): Promise<UsuarioSesion> {
  const respuesta = await pedir<RespuestaSesion>("/auth/iniciar-sesion", {
    method: "POST",
    body: JSON.stringify({ correo: correo, contrasena: contrasena }),
  });

  guardarToken(respuesta.token);
  return respuesta.usuario;
}

export function cerrarSesion() {
  guardarToken("");
}

export interface DatosRegistro {
  nombre: string;
  correo: string;
  contrasena: string;
  codigo: string; // código de registro que da el negocio
}

// Crea la cuenta de un encargado nuevo (POST /api/auth/registro).
export function registrarEncargado(datos: DatosRegistro): Promise<unknown> {
  return pedir<unknown>("/auth/registro", {
    method: "POST",
    body: JSON.stringify(datos),
  });
}