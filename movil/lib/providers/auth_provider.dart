import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AuthProvider extends ChangeNotifier {
  // URL para el emulador de Android.
  static const String baseUrl =
      'http://10.0.2.2:3000/api/auth/clientes';

  bool isGuest = true;

  int? clienteId;
  String? nombre;
  String? telefono;
  String? email;
  String? token;

  bool get isLoggedIn =>
      !isGuest && token != null && token!.isNotEmpty;

  // ==========================================
  // INICIAR SESIÓN
  // ==========================================

  Future<String?> login(
    String email,
    String password,
  ) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/iniciar-sesion'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'correo': email.trim().toLowerCase(),
          'contrasena': password,
        }),
      ).timeout(const Duration(seconds: 15));

      final data = _decodificarRespuesta(res.body);

      if (res.statusCode == 200) {
        return _setUser(data);
      }

      if (res.statusCode == 404) {
        return 'La ruta de inicio de sesión no existe.';
      }

      return data['mensaje']?.toString() ??
          'Credenciales incorrectas.';
    } catch (e) {
      debugPrint('Error de conexión en login: ${e.runtimeType}');

      return 'No se pudo conectar con el servidor.';
    }
  }

  // ==========================================
  // REGISTRAR CLIENTE
  // ==========================================

  Future<String?> register(
    String nombre,
    String telefono,
    String email,
    String password,
  ) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/registro'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'nombre': nombre.trim(),
          'telefono': telefono.trim(),
          'correo': email.trim().toLowerCase(),
          'contrasena': password,
        }),
      ).timeout(const Duration(seconds: 15));

      final data = _decodificarRespuesta(res.body);

      if (res.statusCode == 200 ||
          res.statusCode == 201) {
        return _setUser(data);
      }

      if (res.statusCode == 404) {
        return 'La ruta de registro no existe.';
      }

      return data['mensaje']?.toString() ??
          'No se pudo crear la cuenta.';
    } catch (e) {
      debugPrint('Error de conexión en registro: ${e.runtimeType}');

      return 'No se pudo conectar con el servidor.';
    }
  }



  Map<String, dynamic> _decodificarRespuesta(
    String body,
  ) {
    try {
      final data = jsonDecode(body);

      if (data is Map<String, dynamic>) {
        return data;
      }
    } catch (_) {
      return {};
    }

    return {};
  }

  // ==========================================
  // GUARDAR DATOS DE SESIÓN
  // ==========================================

  String? _setUser(Map<String, dynamic> data) {
    final usuario = data['usuario'];
    final tokenRecibido = data['token'];

    if (usuario is! Map<String, dynamic> ||
        tokenRecibido is! String ||
        tokenRecibido.isEmpty) {
      return 'La respuesta del servidor no es válida.';
    }

    if (usuario['rol'] != 'cliente') {
      return 'Esta cuenta no tiene acceso a la aplicación.';
    }

    final id = int.tryParse(usuario['id'].toString());

    if (id == null || id <= 0) {
      return 'El identificador del cliente no es válido.';
    }

    clienteId = id;
    nombre = usuario['nombre']?.toString();
    telefono = usuario['telefono']?.toString();
    email = usuario['correo']?.toString();
    token = tokenRecibido;

    isGuest = false;

    notifyListeners();

    return null;
  }

  // ==========================================
  // ACCEDER COMO INVITADO
  // ==========================================

  void loginAsGuest() {
    isGuest = true;

    clienteId = null;
    nombre = null;
    telefono = null;
    email = null;
    token = null;

    notifyListeners();
  }

  // ==========================================
  // CERRAR SESIÓN
  // ==========================================

  void logout() {
    loginAsGuest();
  }
  Future<String?> actualizarTelefono(String nuevoTelefono) async {
  final tokenActual = token;

  if (tokenActual == null) {
    return 'Necesitas iniciar sesión.';
  }

  try {
    final res = await http.patch(
      Uri.parse('$baseUrl/telefono'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $tokenActual',
      },
      body: jsonEncode({
        'telefono': nuevoTelefono.trim(),
      }),
    ).timeout(const Duration(seconds: 15));

    final data = _decodificarRespuesta(res.body);

    if (res.statusCode != 200) {
      return data['mensaje']?.toString() ??
          'No se pudo actualizar el teléfono.';
    }

    if (token != tokenActual) {
      return 'La sesión ha cambiado.';
    }

    if (data['telefono'] is! String) {
      return 'Respuesta del servidor no válida.';
    }

    telefono = data['telefono'];
    notifyListeners();

    return null;
  } catch (e) {
    return 'No se pudo conectar con el servidor.';
  }
}
}