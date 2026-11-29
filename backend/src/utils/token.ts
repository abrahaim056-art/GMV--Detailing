import jwt from "jsonwebtoken";
import { DatosToken } from "../types/usuario";

function obtenerClave(): string {
  const clave = process.env.JWT_SECRET;

  if (!clave) {
    throw new Error("Falta JWT_SECRET en el archivo .env");
  }

  return clave;
}

// Generar token de autenticación con duración de 7 días.
export function crearToken(datos: DatosToken): string {
  return jwt.sign(
    {
      id: datos.id,
      rol: datos.rol,
    },
    obtenerClave(),
    {
      expiresIn: "7d",
      algorithm: "HS256",
    }
  );
}

// Verificar que el token sea válido.
export function verificarToken(token: string): DatosToken | null {
  try {
    const contenido = jwt.verify(token, obtenerClave(), {
      algorithms: ["HS256"],
    });

    if (typeof contenido === "string") {
      return null;
    }

    // Validar el ID.
    if (
      typeof contenido.id !== "number" ||
      !Number.isSafeInteger(contenido.id) ||
      contenido.id <= 0
    ) {
      return null;
    }

    // Validar el tipo de usuario.
    if (
      contenido.rol !== "encargado" &&
      contenido.rol !== "cliente"
    ) {
      return null;
    }

    return {
      id: contenido.id,
      rol: contenido.rol,
    };
  } catch {
    return null;
  }
}