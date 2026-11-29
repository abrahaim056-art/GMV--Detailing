function textoVacio(valor: unknown): boolean {
  return typeof valor !== "string" || valor.trim() === "";
}

export function validarRegistro(datos: any): string[] {
  const errores: string[] = [];

  if (textoVacio(datos.nombre)) {
    errores.push("Falta el nombre.");
  }
  if (textoVacio(datos.telefono)) {
    errores.push("Falta el teléfono.");
  }
  if (textoVacio(datos.correo) || !datos.correo.includes("@")) {
    errores.push("El correo no es válido.");
  }
  if (typeof datos.contrasena !== "string" || datos.contrasena.length < 6) {
    errores.push("La contraseña debe tener al menos 6 caracteres.");
  }

  return errores;
}

export function validarInicioSesion(datos: any): string[] {
  const errores: string[] = [];

  if (textoVacio(datos.correo)) {
    errores.push("Escribe tu correo.");
  }
  if (textoVacio(datos.contrasena)) {
    errores.push("Escribe tu contraseña.");
  }

  return errores;
}

// Registro de un encargado nuevo desde la pantalla de inicio de sesión.
// "codigo" es el código de registro que le da el negocio (CODIGO_REGISTRO en el .env).
export function validarRegistroEncargado(datos: any): string[] {
  const errores: string[] = [];
  const cuerpo = datos || {};

  if (textoVacio(cuerpo.nombre)) {
    errores.push("Falta el nombre.");
  } else if (cuerpo.nombre.trim().length > 100) {
    errores.push("El nombre no puede pasar de 100 caracteres.");
  }

  if (textoVacio(cuerpo.correo)) {
    errores.push("Falta el correo.");
  } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cuerpo.correo.trim())) {
    errores.push("El correo no es válido.");
  } else if (cuerpo.correo.trim().length > 100) {
    errores.push("El correo no puede pasar de 100 caracteres.");
  }

  if (typeof cuerpo.contrasena !== "string" || cuerpo.contrasena.length < 6) {
    errores.push("La contraseña debe tener al menos 6 caracteres.");
  } else if (cuerpo.contrasena.length > 72) {
    // bcrypt solo toma en cuenta los primeros 72 caracteres.
    errores.push("La contraseña no puede pasar de 72 caracteres.");
  }

  if (textoVacio(cuerpo.codigo)) {
    errores.push("Falta el código de registro.");
  }

  return errores;
}