
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/bottom_navigator.dart';
import '../widgets/gmv_widgets.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  int? citasCompletadas;
  String? servicioFavorito;
  String? vehiculoFrecuente;
  String? error;
  bool cargando = false;

  @override
  void initState() {
    super.initState();
    cargarEstadisticas();
  }

  // CARGAR ESTADÍSTICAS

  Future<void> cargarEstadisticas() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;

    setState(() {
      cargando = true;
      error = null;
    });

    try {
      final citas = await obtenerMisCitas(auth);

      final completadas = citas.where((c) =>
          ['terminado', 'entregado'].contains(estadoCita(c))).toList();

      final validas = citas.where((c) =>
          !['cancelado', 'no se presentó'].contains(estadoCita(c)));

      if (!mounted) return;

      setState(() {
        citasCompletadas = completadas.length;
        servicioFavorito = favorito(
          completadas.expand(nombresServicios),
        );
        vehiculoFrecuente = favorito(
          validas.map(nombreVehiculo),
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'No se pudieron consultar tus estadísticas.');
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  String? favorito(Iterable<String> valores) {
    final conteo = <String, int>{};

    for (final valor in valores) {
      if (valor.trim().isEmpty) continue;
      conteo[valor] = (conteo[valor] ?? 0) + 1;
    }

    if (conteo.isEmpty) return null;

    final lista = conteo.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return lista.first.key;
  }

  String iniciales(String? nombre) {
    final palabras = (nombre ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty);

    if (palabras.isEmpty) return 'GM';

    return palabras.take(2).map((p) => p[0]).join().toUpperCase();
  }

  // EDITAR TELÉFONO

  Future<void> editarTelefono() async {
    final auth = context.read<AuthProvider>();

    String numero =
        (auth.telefono ?? '').replaceAll(RegExp(r'\D'), '');

    bool guardando = false;
    String? mensajeError;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, actualizar) => PopScope(
          canPop: !guardando,
          child: AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Editar teléfono'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ingresa tu nuevo número de teléfono.',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: numero,
                    enabled: !guardando,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    onChanged: (valor) {
                      numero = valor;
                      if (mensajeError != null) {
                        actualizar(() => mensajeError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Número de teléfono',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      border: const OutlineInputBorder(),
                      errorText: mensajeError,
                      errorMaxLines: 3,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: guardando
                    ? null
                    : () => Navigator.pop(ctx),
                child: const Text(
                  'Cancelar',
                  style: TextStyle(color: Colors.black54),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: Colors.black,
                ),
                onPressed: guardando
                    ? null
                    : () async {
                        if (numero.length != 10) {
                          actualizar(() {
                            mensajeError = 'Ingresa 10 dígitos.';
                          });
                          return;
                        }

                        actualizar(() {
                          guardando = true;
                          mensajeError = null;
                        });

                        final resultado =
                            await auth.actualizarTelefono(numero);

                        if (!ctx.mounted) return;

                        if (resultado == null) {
                          Navigator.pop(ctx);

                          if (mounted) {
                            mostrarAviso(
                              context,
                              'Teléfono actualizado correctamente.',
                            );
                          }
                        } else {
                          actualizar(() {
                            guardando = false;
                            mensajeError = resultado;
                          });
                        }
                      },
                child: Text(
                  guardando ? 'Guardando...' : 'Guardar',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // CERRAR SESIÓN

  Future<void> cerrarSesion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Deseas cerrar tu sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Cerrar sesión',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    context.read<AuthProvider>().logout();

    Navigator.pushNamedAndRemoveUntil(
      context,
      '/login',
      (route) => false,
    );
  }

  void navegar(int index) => navegarGMV(context, 3, index);

  // PANTALLA PRINCIPAL

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: background,
      bottomNavigationBar: BottomNavigation(
        currentIndex: 3,
        onTap: navegar,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: gold,
          onRefresh: cargarEstadisticas,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: encabezadoGMV(
                  'Perfil',
                  marca: 'GMV DETAILING',
                ),
              ),
              if (auth.isGuest)
                perfilInvitado()
              else ...[
                perfilPrincipal(auth),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      estadisticas(),
                      if (error != null) ...[
                        const SizedBox(height: 8),
                        texto(error!, size: 12, color: Colors.grey),
                        TextButton(
                          onPressed: cargarEstadisticas,
                          child: texto('Reintentar', color: gold),
                        ),
                      ],
                      const SizedBox(height: 16),
                      misDatos(auth),
                      const SizedBox(height: 16),
                      garantiaGMV(),
                      const SizedBox(height: 20),
                      botonCerrarSesion(),
                      const SizedBox(height: 12),
                      texto(
                        'GMV Detailing Services · v1.0',
                        size: 11,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ENCABEZADO DEL PERFIL

  Widget perfilPrincipal(AuthProvider auth) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF1B1B1B),
            Color(0xFF353126),
          ],
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(22),
        ),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                width: 85,
                height: 85,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF333530),
                  border: Border.all(color: gold, width: 2),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: texto(
                  iniciales(auth.nombre),
                  size: 28,
                  color: gold,
                  bold: true,
                ),
              ),
              const Positioned(
                right: 2,
                bottom: 2,
                child: CircleAvatar(
                  radius: 10,
                  backgroundColor: gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          texto(
            auth.nombre ?? 'Cliente GMV',
            color: Colors.white,
            size: 22,
            bold: true,
          ),
          const SizedBox(height: 8),
          tarjeta(
            texto('Cliente', color: gold, size: 11, bold: true),
            color: Colors.white12,
            padding: 7,
          ),
        ],
      ),
    );
  }

  // ESTADÍSTICAS DEL CLIENTE

  Widget estadisticas() {
    return Row(
      children: [
        Expanded(
          child: estadistica(
            'CITAS',
            cargando
                ? '...'
                : error != null
                    ? '—'
                    : citasCompletadas?.toString() ?? '—',
            'Completadas',
            Icons.event_available_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: estadistica(
            'FAVORITO',
            cargando
                ? '...'
                : error != null
                    ? 'No disponible'
                    : servicioFavorito ?? 'Sin servicio',
            'Cuidado automotriz',
            Icons.star_outline,
          ),
        ),
      ],
    );
  }

  Widget estadistica(
    String titulo,
    String valor,
    String subtitulo,
    IconData icono,
  ) {
    return SizedBox(
      height: 125,
      child: tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: texto(titulo, size: 10, color: Colors.grey),
                ),
                iconoGMV(icono, size: 30),
              ],
            ),
            const Spacer(),
            texto(
              valor,
              size: titulo == 'CITAS' ? 26 : 14,
              bold: true,
            ),
            texto(subtitulo, size: 11, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  // INFORMACIÓN PERSONAL

  Widget misDatos(AuthProvider auth) {
    return tarjeta(
      Column(
        children: [
          Row(
            children: [
              Expanded(
                child: texto('Mis datos', size: 18, bold: true),
              ),
              texto(
                'INFORMACIÓN ACTIVA',
                size: 9,
                color: darkGold,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Teléfono editable.
          datoPersonal(
            Icons.phone_outlined,
            'TELÉFONO',
            auth.telefono == null || auth.telefono!.trim().isEmpty
                ? 'Sin teléfono registrado'
                : auth.telefono!,
            onTap: editarTelefono,
          ),

          const Divider(height: 24),

          // Correo de solo lectura.
          datoPersonal(
            Icons.email_outlined,
            'CORREO ELECTRÓNICO',
            auth.email ?? 'Sin correo registrado',
          ),

          const Divider(height: 24),

          // Vehículo de solo lectura.
          datoPersonal(
            Icons.directions_car_outlined,
            'VEHÍCULO FRECUENTE',
            cargando
                ? 'Consultando...'
                : error != null
                    ? 'No disponible'
                    : vehiculoFrecuente ?? 'Sin historial de vehículos',
          ),
        ],
      ),
    );
  }

  Widget datoPersonal(
    IconData icono,
    String titulo,
    String valor, {
    VoidCallback? onTap,
  }) {
    return Row(
      children: [
        iconoGMV(icono, color: Colors.black87, size: 38),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              texto(
                titulo,
                size: 10,
                color: Colors.grey,
                bold: true,
              ),
              texto(valor, size: 13, bold: true),
            ],
          ),
        ),
        if (onTap != null)
          IconButton(
            onPressed: onTap,
            tooltip: 'Editar teléfono',
            icon: const Icon(Icons.edit_outlined, size: 18),
          ),
      ],
    );
  }

  // BOTÓN CERRAR SESIÓN

  Widget botonCerrarSesion() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: cerrarSesion,
        icon: const Icon(Icons.logout, size: 19),
        label: const Text('Cerrar sesión'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFC81940),
          side: const BorderSide(color: Color(0xFFC81940)),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
          ),
        ),
      ),
    );
  }

  // PERFIL DE INVITADO

  Widget perfilInvitado() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          const CircleAvatar(
            radius: 45,
            backgroundColor: Color(0xFFF1E8CB),
            child: Icon(
              Icons.person_outline,
              color: gold,
              size: 48,
            ),
          ),
          const SizedBox(height: 20),
          texto(
            'Bienvenido a GMV Detailing',
            size: 22,
            bold: true,
          ),
          const SizedBox(height: 12),
          const Text(
            'Inicia sesión para consultar tu perfil, tus citas y vehículos.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          botonGMV('Iniciar sesión', Icons.login, () {
            Navigator.pushReplacementNamed(context, '/login');
          }),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/registro'),
            child: texto('Crear una cuenta', color: darkGold),
          ),
        ],
      ),
    );
  }
}
