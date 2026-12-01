
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

import '../providers/auth_provider.dart';
import '../widgets/bottom_navigator.dart';
import '../widgets/gmv_widgets.dart';

class AvisosScreen extends StatefulWidget {
  const AvisosScreen({super.key});

  @override
  State<AvisosScreen> createState() => _AvisosScreenState();
}

class _AvisosScreenState extends State<AvisosScreen> {
  List<Map<String, dynamic>> avisos = [];
  bool cargando = true;
  bool soloPendientes = false;
  bool actualizando = false;
  String? error;

  int get pendientes => avisos.where((a) => !estaLeido(a)).length;

  bool estaLeido(Map<String, dynamic> aviso) =>
      aviso['leida'] == true || aviso['leida'] == 1;

  @override
  void initState() {
    super.initState();
    cargarAvisos();
  }

  // CONSULTAR NOTIFICACIONES

  Future<void> cargarAvisos() async {
    final auth = context.read<AuthProvider>();

    setState(() {
      cargando = true;
      error = null;
    });

    try {
      final datos = auth.isLoggedIn
          ? await obtenerDatos('notificaciones', token: auth.token)
          : <Map<String, dynamic>>[];

      datos.sort((a, b) =>
          '${b['creadaEn']}'.compareTo('${a['creadaEn']}'));

      if (!mounted) return;
      setState(() => avisos = datos);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'No se pudieron cargar tus avisos.');
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  // MARCAR NOTIFICACIÓN COMO LEÍDA

  Future<bool> marcarLeido(Map<String, dynamic> aviso) async {
    if (estaLeido(aviso)) return true;

    final auth = context.read<AuthProvider>();
    final id = aviso['id'];

    if (auth.token == null || id == null) return false;

    try {
      final res = await http.patch(
        Uri.parse('$apiUrl/notificaciones/$id/leer'),
        headers: {
          'Authorization': 'Bearer ${auth.token}',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));
      debugPrint('Código HTTP: ${res.statusCode}');
      debugPrint('Respuesta del backend: ${res.body}');

      if (res.statusCode != 200 && res.statusCode != 204) {
        throw Exception('Error HTTP ${res.statusCode}');
      }

      if (!mounted) return false;

      setState(() {
        avisos = avisos.map((a) {
          return a['id'] == id ? {...a, 'leida': true} : a;
        }).toList();
      });

      return true;
    } catch (e) {
      if (mounted) {
        mostrarAviso(context, 'No se pudo actualizar el aviso.');
      }
      return false;
    }
  }

  Future<void> marcarTodos() async {
    if (actualizando || pendientes == 0) return;

    setState(() => actualizando = true);

    try {
      final lista = avisos.where((a) => !estaLeido(a)).toList();

      for (final aviso in lista) {
        if (!mounted) return;
        if (!await marcarLeido(aviso)) break;
      }
    } finally {
      if (mounted) setState(() => actualizando = false);
    }
  }

  // FORMATO DE FECHA

  String formatoFecha(dynamic valor) {
    final fecha = DateTime.tryParse('$valor')?.toLocal();

    if (fecha == null) return 'Fecha no disponible';

    final diferencia = DateTime.now().difference(fecha);

    if (diferencia.isNegative) {
      return '${fecha.day}/${fecha.month}/${fecha.year}';
    }
    if (diferencia.inMinutes < 1) return 'Ahora mismo';

    if (diferencia.inHours < 1) {
      return 'Hace ${diferencia.inMinutes} min';
    }

    if (diferencia.inDays < 1) {
      return 'Hace ${diferencia.inHours} h';
    }

    if (diferencia.inDays == 1) return 'Ayer';

    return '${fecha.day}/${fecha.month}/${fecha.year}';
  }

  // ICONOS SEGÚN EL MENSAJE

  IconData iconoAviso(String mensaje) {
    final texto = mensaje.toLowerCase();

    if (texto.contains('cancelad')) return Icons.event_busy;
    if (texto.contains('terminad') || texto.contains('entregad')) {
      return Icons.check_circle_outline;
    }
    if (texto.contains('proceso')) {
      return Icons.local_car_wash_outlined;
    }
    if (texto.contains('agendad')) {
      return Icons.event_available_outlined;
    }

    return Icons.notifications_none;
  }

  void navegar(int index) => navegarGMV(context, 2, index);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final lista = soloPendientes
        ? avisos.where((a) => !estaLeido(a)).toList()
        : avisos;

    return Scaffold(
      backgroundColor: background,
      bottomNavigationBar: BottomNavigation(
        currentIndex: 2,
        onTap: navegar,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: gold,
          onRefresh: cargarAvisos,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              encabezadoGMV('Avisos', onPerfil: () => navegar(3)),
              const SizedBox(height: 24),

              texto('Notificaciones', size: 26, bold: true),
              const SizedBox(height: 6),
              texto(
                'Mantente informado sobre tus servicios.',
                size: 13,
                color: Colors.grey,
              ),

              const SizedBox(height: 20),

              if (auth.isGuest)
                vistaInvitado()
              else if (cargando)
                const Center(
                  child: CircularProgressIndicator(color: gold),
                )
              else if (error != null)
                tarjeta(
                  Column(
                    children: [
                      const Icon(Icons.wifi_off, color: Colors.grey),
                      const SizedBox(height: 10),
                      texto(error!, color: Colors.grey),
                      TextButton(
                        onPressed: cargarAvisos,
                        child: texto('Reintentar', color: gold),
                      ),
                    ],
                  ),
                )
              else ...[
                resumenAvisos(),
                const SizedBox(height: 20),

                selectorAvisos(),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: texto('Tus avisos', size: 16, bold: true),
                    ),
                    TextButton(
                      onPressed: pendientes == 0 || actualizando
                          ? null
                          : marcarTodos,
                      child: texto(
                        actualizando
                            ? 'Actualizando...'
                            : 'Marcar todos como leídos',
                        size: 11,
                        color: pendientes == 0 ? Colors.grey : gold,
                      ),
                    ),
                  ],
                ),

                if (lista.isEmpty)
                  sinAvisos()
                else
                  ...lista.map(tarjetaAviso),

                const SizedBox(height: 16),
                garantiaGMV(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // RESUMEN DE AVISOS

  Widget resumenAvisos() {
    return tarjeta(
      Row(
        children: [
          iconoGMV(
            Icons.notifications_active_outlined,
            fondo: Colors.white12,
            size: 46,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                texto(
                  '$pendientes avisos sin leer',
                  color: Colors.white,
                  size: 18,
                  bold: true,
                ),
                const SizedBox(height: 5),
                texto(
                  'Actualizaciones de tus citas y servicios.',
                  color: Colors.white70,
                  size: 12,
                ),
              ],
            ),
          ),
        ],
      ),
      color: dark,
    );
  }

  // FILTROS

  Widget selectorAvisos() {
    return tarjeta(
      Row(
        children: [
          Expanded(child: pestana('Todos (${avisos.length})', false)),
          Expanded(child: pestana('Sin leer ($pendientes)', true)),
        ],
      ),
      color: const Color(0xFFEAEAEA),
      padding: 4,
    );
  }

  Widget pestana(String titulo, bool valor) {
    final seleccionada = soloPendientes == valor;

    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () => setState(() => soloPendientes = valor),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: seleccionada ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: texto(
          titulo,
          size: 13,
          bold: seleccionada,
          color: seleccionada ? gold : Colors.grey,
        ),
      ),
    );
  }

  // TARJETA DE NOTIFICACIÓN

  Widget tarjetaAviso(Map<String, dynamic> aviso) {
    final leida = estaLeido(aviso);
    final mensaje = '${aviso['mensaje'] ?? 'Nueva notificación'}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: actualizando ? null : () => verAviso(aviso),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: leida ? Colors.grey.shade200 : gold.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                iconoGMV(
                  iconoAviso(mensaje),
                  color: leida ? Colors.grey : gold,
                  fondo: leida
                      ? Colors.grey.shade100
                      : gold.withValues(alpha: 0.08),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      texto(
                        'Actualización de servicio',
                        size: 14,
                        bold: true,
                      ),
                      const SizedBox(height: 6),
                      texto(
                        mensaje,
                        size: 12,
                        color: Colors.black54,
                      ),
                      const SizedBox(height: 8),
                      texto(
                        formatoFecha(aviso['creadaEn']),
                        size: 11,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),

                if (!leida)
                  const CircleAvatar(
                    radius: 4,
                    backgroundColor: gold,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // VER NOTIFICACIÓN COMPLETA

  Future<void> verAviso(Map<String, dynamic> aviso) async {
    if (actualizando) return;

    setState(() => actualizando = true);
    await marcarLeido(aviso);

    if (!mounted) return;
    setState(() => actualizando = false);

    final mensaje = '${aviso['mensaje'] ?? 'Nueva notificación'}';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              iconoGMV(iconoAviso(mensaje), size: 50),
              const SizedBox(height: 16),
              texto('Detalle del aviso', size: 22, bold: true),
              const SizedBox(height: 12),
              Text(mensaje),
              const SizedBox(height: 12),
              texto(
                formatoFecha(aviso['creadaEn']),
                color: Colors.grey,
                size: 12,
              ),
              const SizedBox(height: 24),
              botonGMV('Cerrar', Icons.check, () => Navigator.pop(ctx)),
            ],
          ),
        ),
      ),
    );
  }

  // SIN NOTIFICACIONES

  Widget sinAvisos() {
    return tarjeta(
      Column(
        children: [
          const SizedBox(height: 20),
          const Icon(Icons.notifications_off_outlined, size: 48, color: gold),
          const SizedBox(height: 16),

          texto(
            soloPendientes ? 'Estás al día' : 'No tienes avisos',
            size: 18,
            bold: true,
          ),

          const SizedBox(height: 8),

          Text(
            soloPendientes
                ? 'No tienes notificaciones pendientes de leer.'
                : 'Aquí aparecerán las actualizaciones de tus citas.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // MODO INVITADO

  Widget vistaInvitado() {
    return tarjeta(
      Column(
        children: [
          const Icon(Icons.lock_outline, size: 48, color: gold),
          const SizedBox(height: 16),
          texto('Consulta tus avisos', size: 20, bold: true),
          const SizedBox(height: 10),
          const Text(
            'Inicia sesión para recibir actualizaciones de tus citas.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          botonGMV('Iniciar sesión', Icons.login, () {
            Navigator.pushReplacementNamed(context, '/login');
          }),
        ],
      ),
    );
  }
}
