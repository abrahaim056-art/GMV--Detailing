import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/bottom_navigator.dart';
import '../widgets/gmv_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> servicios = [];
  Map<String, dynamic>? proximaCita;

  bool cargandoServicios = true;
  bool cargandoCitas = true;
  String? errorServicios;
  String? errorCitas;

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    await Future.wait([cargarServicios(), cargarCitas()]);
  }

  Future<void> cargarServicios() async {
    setState(() {
      cargandoServicios = true;
      errorServicios = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      final datos = await obtenerDatos('servicios', token: auth.token);

      if (!mounted) return;
      setState(() => servicios = datos);
    } catch (e) {
      if (!mounted) return;
      setState(() => errorServicios = 'No se pudieron cargar los servicios.');
    } finally {
      if (mounted) setState(() => cargandoServicios = false);
    }
  }

  Future<void> cargarCitas() async {
    setState(() {
      cargandoCitas = true;
      errorCitas = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      final citas = await obtenerMisCitas(auth);

      final activas = citas.where((c) {
        return ['agendado', 'recibido', 'en proceso', 'terminado']
            .contains(estadoCita(c));
      }).toList();

      activas.sort((a, b) =>
          '${a['fecha']} ${a['hora']}'
              .compareTo('${b['fecha']} ${b['hora']}'));

      if (!mounted) return;

      setState(() {
        proximaCita = activas.isEmpty ? null : activas.first;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => errorCitas = 'No se pudieron consultar tus citas.');
    } finally {
      if (mounted) setState(() => cargandoCitas = false);
    }
  }

  void navegar(int index) => navegarGMV(context, 0, index);

  void agendar() {
    if (context.read<AuthProvider>().isGuest) {
      Navigator.pushReplacementNamed(context, '/login');
    } else {
      mostrarAviso(context, 'Agendar cita: próximamente.');
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final nombre = auth.nombre?.trim() ?? '';

    return Scaffold(
      backgroundColor: background,
      bottomNavigationBar: BottomNavigation(
        currentIndex: 0,
        onTap: navegar,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: gold,
          onRefresh: cargarDatos,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              encabezadoGMV(
                'Inicio',
                onPerfil: () => navegar(3),
                onAvisos: () => navegar(2),
              ),
              const SizedBox(height: 24),
              texto(
                auth.isGuest ? 'Bienvenido' : 'Bienvenido de nuevo',
                color: Colors.grey,
                size: 13,
              ),
              texto(
                auth.isGuest
                    ? 'Hola, Invitado'
                    : 'Hola, ${nombre.isEmpty ? 'Cliente' : nombre.split(' ').first}',
                size: 26,
                bold: true,
              ),
              const SizedBox(height: 24),
              auth.isGuest ? modoInvitado() : tarjetaCita(),
              const SizedBox(height: 20),
              botonGMV('Agendar nueva cita', Icons.edit_calendar, agendar),
              const SizedBox(height: 24),
              seccionServicios(),
              const SizedBox(height: 24),
              catalogoVehiculos(),
              const SizedBox(height: 16),
              garantiaGMV(),
            ],
          ),
        ),
      ),
    );
  }

  Widget modoInvitado() {
    return tarjeta(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          texto('● MODO INVITADO', color: gold, bold: true, size: 12),
          const SizedBox(height: 14),
          texto('Explora nuestros servicios',
              color: Colors.white, size: 20, bold: true),
          const SizedBox(height: 8),
          texto('Inicia sesión para agendar citas y guardar tus vehículos.',
              color: Colors.white70, size: 13),
          const SizedBox(height: 16),
          botonGMV('Iniciar sesión', Icons.login, () {
            Navigator.pushReplacementNamed(context, '/login');
          }),
        ],
      ),
      color: dark,
    );
  }

  Widget tarjetaCita() {
    final cita = proximaCita;

    return tarjeta(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: texto('● TU PRÓXIMA CITA',
                    size: 11, color: gold, bold: true),
              ),
              if (cita != null && errorCitas == null)
                tarjeta(
                  texto('${cita['estado']}'.toUpperCase(),
                      size: 10, bold: true),
                  color: const Color(0xFFECEAE0),
                  padding: 8,
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (cargandoCitas)
            const Center(child: CircularProgressIndicator(color: gold))
          else if (errorCitas != null) ...[
            texto(errorCitas!, color: Colors.white),
            TextButton(
              onPressed: cargarCitas,
              child: texto('Reintentar', color: gold),
            ),
          ] else if (cita == null) ...[
            texto('No tienes citas próximas',
                color: Colors.white, size: 20, bold: true),
            const SizedBox(height: 8),
            texto('Agenda el próximo cuidado de tu vehículo.',
                color: Colors.white70, size: 12),
          ] else ...[
            datoCita(
              Icons.calendar_month_outlined,
              '${formatoFecha(cita['fecha'])} · ${cita['hora'] ?? ''}',
              'Servicio de cuidado automotriz',
            ),
            const Divider(color: Colors.white24, height: 30),
            Row(
              children: [
                Expanded(
                  child: datoCita(Icons.directions_car,
                      'VEHÍCULO', nombreVehiculo(cita)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: datoCita(
                    Icons.auto_awesome,
                    'SERVICIO',
                    nombresServicios(cita).isEmpty
                        ? 'Servicio contratado'
                        : nombresServicios(cita).join(', '),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => navegar(1),
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: Text(cita == null ? 'Consultar mis citas' : 'Ver detalle'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white12,
                foregroundColor: const Color(0xFFF1D17C),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
      color: dark,
      padding: 20,
    );
  }

  Widget datoCita(IconData icono, String titulo, String valor) {
    return Row(
      children: [
        iconoGMV(icono, fondo: Colors.white12, size: 35),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              texto(titulo, color: Colors.white, bold: true, size: 12),
              texto(valor, color: Colors.white70, size: 11),
            ],
          ),
        ),
      ],
    );
  }

  Widget seccionServicios() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: texto('Nuestros servicios', size: 19, bold: true)),
            if (!cargandoServicios && errorServicios == null)
              texto('${servicios.length} DISPONIBLES',
                  size: 10, color: Colors.grey, bold: true),
          ],
        ),
        const SizedBox(height: 14),
        if (cargandoServicios)
          const Center(child: CircularProgressIndicator(color: gold))
        else if (errorServicios != null) ...[
          texto(errorServicios!, color: Colors.black54),
          TextButton(
            onPressed: cargarServicios,
            child: texto('Reintentar', color: gold),
          ),
        ] else if (servicios.isEmpty)
          texto('No hay servicios disponibles.', color: Colors.grey)
        else
          SizedBox(
            height: 156,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: servicios.length,
              separatorBuilder: (_, index) => const SizedBox(width: 10),
              itemBuilder: (_, index) => servicioCard(servicios[index], index),
            ),
          ),
      ],
    );
  }

  Widget servicioCard(Map<String, dynamic> servicio, int index) {
    const iconos = [
      Icons.local_car_wash_outlined,
      Icons.auto_awesome,
      Icons.cleaning_services_outlined,
    ];

    return SizedBox(
      width: 145,
      child: tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            iconoGMV(iconos[index % iconos.length]),
            const SizedBox(height: 10),
            texto('${servicio['nombre'] ?? 'Servicio'}', size: 13, bold: true),
            const Spacer(),
            Row(
              children: [
                texto('Desde', size: 11, color: Colors.grey),
                const Spacer(),
                Flexible(
                  child: texto(
                    servicio['precio'] == null
                        ? 'Consultar'
                        : '\$${servicio['precio']}',
                    color: darkGold,
                    size: 16,
                    bold: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget catalogoVehiculos() {
    return InkWell(
      onTap: () => mostrarAviso(context, 'Catálogo: próximamente.'),
      child: tarjeta(
        Row(
          children: [
            iconoGMV(Icons.directions_car_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  texto('Catálogo de vehículos', bold: true),
                  texto('Consulta los vehículos y categorías disponibles.',
                      size: 12, color: Colors.grey),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
