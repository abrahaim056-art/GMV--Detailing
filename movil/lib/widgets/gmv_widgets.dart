import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../providers/auth_provider.dart';

// Paleta del logo: rojo de marca, rojo oscuro, rojo claro (para fondos negros).
// "gold" es un nombre histórico: ahora es el rojo de marca.
const gold = Color(0xFFC00000);
const accent = Color(0xFFFF4D4D);
const dark = Color(0xFF292D2C);
const background = Color(0xFFF6F6F6);
const darkGold = Color(0xFF8B0000);

String get apiUrl =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:3000/api'
        : 'http://localhost:3000/api';

// Consultas al backend.
Future<List<Map<String, dynamic>>> obtenerDatos(
  String ruta, {
  String? token,
}) async {
  final res = await http.get(
    Uri.parse('$apiUrl/$ruta'),
    headers: {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    },
  ).timeout(const Duration(seconds: 15));

  if (res.statusCode != 200) {
    throw Exception('Error HTTP ${res.statusCode}');
  }

  final data = jsonDecode(res.body);
  if (data is! List) throw Exception('Respuesta inválida');

  return data.map((e) => Map<String, dynamic>.from(e)).toList();
}

Future<List<Map<String, dynamic>>> obtenerMisCitas(
  AuthProvider auth,
) async {
  if (!auth.isLoggedIn || auth.clienteId == null) return [];

  final citas = await obtenerDatos('citas', token: auth.token);

  return citas.where((cita) {
    final id = cita['clienteId'] ?? cita['usuarioId'];
    return id.toString() == auth.clienteId.toString();
  }).toList();
}

String nombreVehiculo(Map<String, dynamic> cita) {
  final vehiculo = cita['vehiculo'];

  if (vehiculo is Map) {
    return vehiculo['descripcion']?.toString() ?? 'Vehículo';
  }

  return cita['vehiculoDescripcion']?.toString() ??
      vehiculo?.toString() ??
      'Vehículo';
}

List<String> nombresServicios(Map<String, dynamic> cita) {
  final servicios = cita['servicios'];

  if (servicios is List) {
    return servicios.map((s) {
      return s is Map ? '${s['nombre'] ?? 'Servicio'}' : '$s';
    }).toList();
  }

  return [];
}

String estadoCita(Map<String, dynamic> cita) =>
    '${cita['estado'] ?? ''}'.trim().toLowerCase();

// Textos reutilizables.
Widget texto(String valor, {
  double size = 14,
  Color color = Colors.black87,
  bool bold = false,
}) {
  return Text(
    valor,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: size,
      color: color,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
    ),
  );
}

// Tarjetas reutilizables.
Widget tarjeta(Widget child, {
  Color color = Colors.white,
  double padding = 16,
}) {
  return Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );
}

// Iconos con fondo.
Widget iconoGMV(IconData icono, {
  Color color = gold,
  Color fondo = const Color(0xFFF3F3F3),
  double size = 42,
}) {
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: fondo,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icono, color: color, size: 22),
  );
}

// Botón dorado reutilizable.
Widget botonGMV(String titulo, IconData icono, VoidCallback accion) {
  return SizedBox(
    width: double.infinity,
    height: 52,
    child: ElevatedButton.icon(
      onPressed: accion,
      icon: Icon(icono),
      label: Text(
        titulo,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: gold,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    ),
  );
}

// Encabezado compartido.
Widget encabezadoGMV(
  String titulo, {
  String marca = 'GMV Detailing',
  VoidCallback? onPerfil,
  VoidCallback? onAvisos,
}) {
  return Row(
    children: [
      Image.asset(
        'assets/logo-gmv.png',
        width: 64,
        height: 42,
        fit: BoxFit.contain,
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            texto(marca, size: 10, color: darkGold, bold: true),
            texto(titulo, size: 20, bold: true),
          ],
        ),
      ),
      if (onAvisos != null)
        IconButton(
          onPressed: onAvisos,
          icon: const Icon(Icons.notifications_none),
        ),
      InkWell(
        onTap: onPerfil,
        child: iconoGMV(
          Icons.person_outline,
          fondo: darkGold,
          color: Colors.white,
          size: 36,
        ),
      ),
    ],
  );
}

void mostrarAviso(BuildContext context, String mensaje) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(mensaje)),
  );
}

// Navegación compartida.
void navegarGMV(BuildContext context, int actual, int destino) {
  if (actual == destino) return;

  switch (destino) {
    case 0:
      Navigator.pushReplacementNamed(context, '/home');
      break;

    case 1:
      Navigator.pushReplacementNamed(context, '/mis-citas');
      break;

    case 2:
      Navigator.pushReplacementNamed(context, '/avisos');
      break;

    case 3:
      Navigator.pushReplacementNamed(context, '/perfil');
      break;
  }
}

// Tarjeta de garantía reutilizable.
Widget garantiaGMV() {
  return tarjeta(
    Row(
      children: [
        iconoGMV(Icons.verified_outlined,
            fondo: gold, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              texto('Garantía GMV Care', bold: true, size: 13),
              texto('Cuidado artesanal certificado.',
                  size: 11, color: Colors.grey),
            ],
          ),
        ),
      ],
    ),
    color: const Color(0xFFEFEFEF),
  );
}
