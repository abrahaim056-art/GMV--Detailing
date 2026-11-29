import "dotenv/config";
import { pool } from "../config/database";
import * as usuariosRepository from "../repositories/usuariosRepository";
import { cifrar } from "../utils/contrasenas";

// Crea una cuenta de encargado.
async function main() {
  const nombre = process.argv[2];
  const correo = process.argv[3];
  const contrasena = process.argv[4];

  try {
    if (!nombre || !correo || !contrasena) {
      console.log(
        'Uso: npm run crear-encargado -- "Nombre" correo@ejemplo.com contraseña'
      );
      process.exitCode = 1;
      return;
    }

    const nombreLimpio = nombre.trim();
    const correoLimpio = correo.trim().toLowerCase();

    // Verificar si el correo ya existe, incluso en cuentas inactivas.
    const [filas] = await pool.query(
      "SELECT id FROM encargados WHERE correo = ?",
      [correoLimpio]
    );

    if (Array.isArray(filas) && filas.length > 0) {
      console.log("Ya existe una cuenta con ese correo.");
      return;
    }

    // Generar el hash de la contraseña.
    const contrasenaHash = await cifrar(contrasena);

    // Registrar al encargado.
    const id = await usuariosRepository.crear({
      nombre: nombreLimpio,
      correo: correoLimpio,
      contrasenaHash: contrasenaHash,
    });

    console.log("Encargado creado correctamente con ID: " + id);
  } finally {
    await pool.end();
  }
}

main().catch((error) => {
  console.error("Error al crear el encargado:", error);
  process.exitCode = 1;
});