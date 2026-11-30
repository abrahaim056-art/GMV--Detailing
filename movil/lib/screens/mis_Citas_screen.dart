import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/bottom_navigator.dart';
import '../widgets/gmv_widgets.dart';

class MisCitasScreen extends StatefulWidget {
  const MisCitasScreen({super.key});

  @override
  State<MisCitasScreen> createState() => _MisCitasScreenState();
}

class _MisCitasScreenState extends State<MisCitasScreen> {
  List<Map<String, dynamic>> citas = [];
  bool cargando = true;
  bool historial = false;
  String? error;

  static const estadosHistorial = [
    'entregado',
    'cancelado',
    'no se presentó',
  ];

  List<Map<String, dynamic>> get proximas => citas
      .where((c) => !estadosHistorial.contains(estadoCita(c)))
      .toList();

  List<Map<String, dynamic>> get anteriores => citas
      .where((c) => estadosHistorial.contains(estadoCita(c)))
      .toList();

  @override
  void initState() {
    super.initState();
    cargarCitas();
  }

  // CONSULTAR CITAS DEL BACKEND

  Future<void> cargarCitas() async {
    setState(() {
      cargando = true;
      error = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      final datos = await obtenerMisCitas(auth);

      datos.sort((a, b) =>
          '${a['fecha']} ${a['hora']}'
              .compareTo('${b['fecha']} ${b['hora']}'));

      if (!mounted) return;
      setState(() => citas = datos);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'No se pudieron consultar tus citas.');
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  // FORMATO DE FECHA

  String formatoFecha(dynamic valor) {
    final fecha = DateTime.tryParse('$valor');

    if (fecha == null) return 'Fecha por confirmar';

    const dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    const meses = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];

    return '${dias[fecha.weekday - 1]} '
        '${fecha.day} ${meses[fecha.month - 1]}';
  }

  String formatoHora(dynamic valor) {
    final hora = valor?.toString() ?? '';
    return hora.length >= 5 ? hora.substring(0, 5) : hora;
  }

  // COLORES DE LOS SIETE ESTADOS

  Color colorEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'agendado':
        return Colors.grey.shade700;
      case 'recibido':
        return Colors.blue.shade700;
      case 'en proceso':
        return darkGold;
      case 'terminado':
        return Colors.green.shade700;
      case 'entregado':
        return dark;
      case 'no se presentó':
        return Colors.deepOrange;
      case 'cancelado':
        return Colors.red.shade700;
      default:
        return Colors.grey;
    }
  }

  // NAVEGACIÓN

  void navegar(int index) => navegarGMV(context, 1, index);

  void agendar() {
    if (context.read<AuthProvider>().isGuest) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    mostrarAviso(context, 'Agendar cita: próximamente.');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final lista = historial ? anteriores.reversed.toList() : proximas;

    return Scaffold(
      backgroundColor: background,
      bottomNavigationBar: BottomNavigation(
        currentIndex: 1,
        onTap: navegar,
      ),
      floatingActionButton: auth.isGuest
          ? null
          : FloatingActionButton.extended(
              onPressed: agendar,
              backgroundColor: gold,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text(
                'Agendar',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
      body: SafeArea(
        child: RefreshIndicator(
          color: gold,
          onRefresh: cargarCitas,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              encabezadoGMV(
                'Mis citas',
                onPerfil: () => navegar(3),
                onAvisos: () => navegar(2),
              ),
              const SizedBox(height: 26),
              texto('Mis citas', size: 26, bold: true),
              const SizedBox(height: 6),
              texto(
                'Gestiona el cuidado de tu vehículo.',
                color: Colors.grey,
                size: 13,
              ),
              const SizedBox(height: 24),

              if (auth.isGuest)
                vistaInvitado()
              else ...[
                selectorCitas(),
                const SizedBox(height: 20),

                if (cargando)
                  const Center(
                    child: CircularProgressIndicator(color: gold),
                  )
                else if (error != null)
                  tarjeta(
                    Column(
                      children: [
                        const Icon(Icons.wifi_off, color: Colors.grey),
                        const SizedBox(height: 12),
                        texto(error!, color: Colors.grey),
                        TextButton(
                          onPressed: cargarCitas,
                          child: texto('Reintentar', color: darkGold),
                        ),
                      ],
                    ),
                  )
                else if (lista.isEmpty)
                  sinCitas()
                else
                  ...lista.map(tarjetaCita),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // PESTAÑAS PRÓXIMAS E HISTORIAL

  Widget selectorCitas() {
    return tarjeta(
      Row(
        children: [
          Expanded(
            child: pestana('Próximas', proximas.length, false),
          ),
          Expanded(
            child: pestana('Historial', anteriores.length, true),
          ),
        ],
      ),
      color: const Color(0xFFEAEAEA),
      padding: 4,
    );
  }

  Widget pestana(String titulo, int cantidad, bool valor) {
    final seleccionada = historial == valor;

    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () => setState(() => historial = valor),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: seleccionada ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            texto(
              titulo,
              size: 13,
              bold: seleccionada,
              color: seleccionada ? Colors.black87 : Colors.grey,
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 10,
              backgroundColor:
                  seleccionada ? gold : Colors.grey.shade300,
              child: texto(
                '$cantidad',
                size: 10,
                bold: true,
                color: seleccionada ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // TARJETA DE CITA

  Widget tarjetaCita(Map<String, dynamic> cita) {
    final estado = '${cita['estado'] ?? 'Agendado'}';
    final color = colorEstado(estado);
    final servicios = nombresServicios(cita);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => verDetalle(cita),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: estadoCita(cita) == 'en proceso'
                    ? gold
                    : const Color(0xFFEEEEEE),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: texto(
                        '${formatoFecha(cita['fecha'])} · '
                        '${formatoHora(cita['hora'])}',
                        size: 11,
                        color: Colors.black54,
                      ),
                    ),
                    etiquetaEstado(estado, color),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    iconoGMV(
                      Icons.directions_car_outlined,
                      fondo: const Color(0xFFF3F3F3),
                      size: 46,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          texto(nombreVehiculo(cita), bold: true),
                          const SizedBox(height: 4),
                          texto(
                            servicios.isEmpty
                                ? 'Servicio contratado'
                                : servicios.join(' + '),
                            size: 12,
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.grey,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget etiquetaEstado(String estado, Color color) {
    final entregado = estado.toLowerCase() == 'entregado';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: entregado ? dark : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: texto(
        estado.toUpperCase(),
        color: entregado ? accent : color,
        size: 9,
        bold: true,
      ),
    );
  }

  // DETALLE BÁSICO DE LA CITA

  void verDetalle(Map<String, dynamic> cita) {
    final estado = '${cita['estado'] ?? 'Agendado'}';
    final servicios = nombresServicios(cita);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              texto('Detalle de cita', size: 22, bold: true),
              const SizedBox(height: 16),
              etiquetaEstado(estado, colorEstado(estado)),
              const SizedBox(height: 20),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: iconoGMV(Icons.calendar_month),
                title: const Text('Fecha y hora'),
                subtitle: Text(
                  '${formatoFecha(cita['fecha'])} · '
                  '${formatoHora(cita['hora'])}',
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: iconoGMV(Icons.directions_car_outlined),
                title: const Text('Vehículo'),
                subtitle: Text(nombreVehiculo(cita)),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: iconoGMV(Icons.auto_awesome),
                title: const Text('Servicios'),
                subtitle: Text(
                  servicios.isEmpty
                      ? 'Servicio contratado'
                      : servicios.join(', '),
                ),
              ),
              const SizedBox(height: 20),
              botonGMV('Cerrar', Icons.check, () => Navigator.pop(ctx)),
            ],
          ),
        ),
      ),
    );
  }

  // VISTA SIN CITAS

  Widget sinCitas() {
    return tarjeta(
      Column(
        children: [
          const SizedBox(height: 20),
          const Icon(Icons.event_note, size: 48, color: gold),
          const SizedBox(height: 14),
          texto(
            historial ? 'Sin historial de citas' : 'No tienes citas próximas',
            size: 17,
            bold: true,
          ),
          const SizedBox(height: 8),
          const Text(
            'Tus citas aparecerán aquí cuando estén registradas.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 20),
          if (!historial)
            botonGMV('Agendar nueva cita', Icons.add, agendar),
        ],
      ),
    );
  }

  // VISTA PARA INVITADOS

  Widget vistaInvitado() {
    return tarjeta(
      Column(
        children: [
          const Icon(Icons.lock_outline, size: 48, color: gold),
          const SizedBox(height: 16),
          texto('Consulta tus citas', size: 20, bold: true),
          const SizedBox(height: 10),
          const Text(
            'Inicia sesión para consultar y gestionar tus citas.',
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
