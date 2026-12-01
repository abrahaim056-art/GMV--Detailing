import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

import '../providers/auth_provider.dart';
import '../widgets/gmv_widgets.dart';

class AgendarCitaScreen extends StatefulWidget {
  const AgendarCitaScreen({super.key});

  @override
  State<AgendarCitaScreen> createState() => _AgendarCitaScreenState();
}

class _AgendarCitaScreenState extends State<AgendarCitaScreen> {
  static const rojo = Color(0xFFC90000);

  static const marcas = [
    'KIA', 'Ford', 'Chevrolet', 'Subaru', 'Mazda',
    'Volkswagen', 'Honda', 'Toyota', 'Hyundai', 'Tesla',
  ];

  List<Map<String, dynamic>> vehiculos = [];
  List<Map<String, dynamic>> servicios = [];
  final Set<String> seleccionados = {};

  final nombreCtrl = TextEditingController();
  final telefonoCtrl = TextEditingController();
  final correoCtrl = TextEditingController();
  final modeloCtrl = TextEditingController();
  final anioCtrl = TextEditingController();
  String? marcaInvitado;

  int? vehiculoId;
  DateTime? fecha;
  TimeOfDay? hora;

  bool cargando = true;
  bool guardando = false;
  String? error;

  List<Map<String, dynamic>> get elegidos => servicios
      .where((s) => seleccionados.contains('${s['id']}'))
      .toList();

  double numero(dynamic valor) => double.tryParse('$valor') ?? 0;

  double get total =>
      elegidos.fold<double>(0, (t, s) => t + numero(s['precio']));

  int get minutos =>
      elegidos.fold<int>(0, (t, s) => t + numero(s['minutos']).toInt());

  String dinero(double valor) => '\$${valor.toStringAsFixed(2)}';

  String dos(int valor) => valor.toString().padLeft(2, '0');

  String get fechaTexto =>
      fecha == null
          ? 'Seleccionar fecha'
          : '${fecha!.year}-${dos(fecha!.month)}-${dos(fecha!.day)}';

  String get horaTexto =>
      hora == null
          ? 'Seleccionar hora'
          : '${dos(hora!.hour)}:${dos(hora!.minute)}';

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  @override
  void dispose() {
    nombreCtrl.dispose();
    telefonoCtrl.dispose();
    correoCtrl.dispose();
    modeloCtrl.dispose();
    anioCtrl.dispose();
    super.dispose();
  }

  // CONSULTAR DATOS

  Future<void> cargarDatos() async {
    final auth = context.read<AuthProvider>();

    setState(() {
      cargando = true;
      error = null;
    });

    try {
      final datos = await Future.wait([
        auth.isLoggedIn
            ? obtenerDatos('vehiculos', token: auth.token)
            : Future.value(<Map<String, dynamic>>[]),
        obtenerDatos('servicios'),
      ]);

      if (!mounted) return;

      setState(() {
        vehiculos = datos[0];
        servicios = datos[1]
            .where((s) => s['activo'] == true || s['activo'] == 1)
            .toList();

        if (!vehiculos.any((v) => '${v['id']}' == '$vehiculoId')) {
          vehiculoId = vehiculos.isEmpty
              ? null
              : int.tryParse('${vehiculos.first['id']}');
        }

        seleccionados.removeWhere(
          (id) => !servicios.any((s) => '${s['id']}' == id),
        );
      });
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No se pudieron cargar los datos.');
      }
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  // ENVIAR DATOS AL BACKEND

  Future<Map<String, dynamic>> enviar(
    String ruta,
    Map<String, dynamic> datos,
  ) async {
    final auth = context.read<AuthProvider>();

    if (ruta != 'citas/invitado' && !auth.isLoggedIn) {
      throw Exception('Necesitas iniciar sesión.');
    }

    final res = await http.post(
      Uri.parse('$apiUrl/$ruta'),
      headers: {
        'Content-Type': 'application/json',
        if (ruta != 'citas/invitado')
          'Authorization': 'Bearer ${auth.token}',
      },
      body: jsonEncode(datos),
    ).timeout(const Duration(seconds: 15));

    final contenido = jsonDecode(res.body);

    if (contenido is! Map<String, dynamic>) {
      throw Exception('Respuesta del servidor no válida.');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final errores = contenido['errores'];

      throw Exception(
        errores is List && errores.isNotEmpty
            ? errores.join('\n')
            : contenido['mensaje'] ?? 'No se pudo realizar la operación.',
      );
    }

    return contenido;
  }

  String mensajeError(Object e) =>
      e.toString().replaceFirst('Exception: ', '');

  // REGISTRAR VEHÍCULO

  Future<void> registrarVehiculo() async {
    String? marca;
    String modelo = '', anio = '';
    String? mensaje;
    bool registrando = false;

    final nuevo = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, actualizar) => PopScope(
          canPop: !registrando,
          child: AlertDialog(
            title: const Text('Registrar vehículo'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: marca,
                    isExpanded: true,
                    decoration: campo('Marca'),
                    items: marcas.map((m) =>
                        DropdownMenuItem(value: m, child: Text(m))).toList(),
                    onChanged: registrando
                        ? null
                        : (v) => actualizar(() => marca = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    enabled: !registrando,
                    decoration: campo('Modelo'),
                    onChanged: (v) => modelo = v,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    enabled: !registrando,
                    decoration: campo('Año'),
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    onChanged: (v) => anio = v,
                  ),
                  if (mensaje != null)
                    texto(mensaje!, color: rojo, size: 12),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: registrando ? null : () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: registrando ? null : () async {
                  final year = int.tryParse(anio);

                  if (marca == null || modelo.trim().isEmpty ||
                      year == null || year < 1900 ||
                      year > DateTime.now().year + 1) {
                    actualizar(() => mensaje = 'Completa los datos correctamente.');
                    return;
                  }

                  actualizar(() {
                    registrando = true;
                    mensaje = null;
                  });

                  try {
                    final v = await enviar('vehiculos', {
                      'descripcion': '$marca ${modelo.trim()} $year',
                      'categoria': marca,
                    });

                    if (ctx.mounted) Navigator.pop(ctx, v);
                  } catch (e) {
                    if (!ctx.mounted) return;

                    actualizar(() {
                      registrando = false;
                      mensaje = mensajeError(e);
                    });
                  }
                },
                child: texto(
                  registrando ? 'Registrando...' : 'Registrar',
                  color: rojo,
                  bold: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (nuevo == null || !mounted) return;

    setState(() {
      vehiculos.add(nuevo);
      vehiculoId = int.tryParse('${nuevo['id']}');
    });

    mostrarAviso(context, 'Vehículo registrado correctamente.');
  }

  InputDecoration campo(String titulo) => InputDecoration(
        labelText: titulo,
        border: const OutlineInputBorder(),
      );

  // FECHA Y HORA

  Future<void> seleccionarFecha() async {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final limite = hoy.add(const Duration(days: 90));

    final resultado = await showDatePicker(
      context: context,
      initialDate: fecha != null && !fecha!.isBefore(hoy)
          ? fecha!
          : hoy,
      firstDate: hoy,
      lastDate: limite,
      builder: temaSelector,
    );

    if (resultado != null && mounted) {
      setState(() {
        fecha = resultado;
        hora = null;
      });
    }
  }

  Future<void> seleccionarHora() async {
    final resultado = await showTimePicker(
      context: context,
      initialTime: hora ?? const TimeOfDay(hour: 9, minute: 0),
      builder: temaSelector,
    );

    if (resultado != null && mounted) {
      setState(() => hora = resultado);
    }
  }

  Widget temaSelector(BuildContext context, Widget? child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: rojo),
        ),
        child: child!,
      );

  // AGENDAR CITA

  Future<void> confirmarCita() async {
    if (guardando) return;

    final invitado = !context.read<AuthProvider>().isLoggedIn;
    final nombre = nombreCtrl.text.trim();
    final telefono = telefonoCtrl.text.trim();
    final correo = correoCtrl.text.trim();
    final modelo = modeloCtrl.text.trim();
    final anio = int.tryParse(anioCtrl.text);
    final descripcion = '$marcaInvitado $modelo $anio';
    String? aviso;

    if (invitado && (nombre.length < 3 || nombre.length > 100)) {
      aviso = 'Ingresa un nombre válido.';
    } else if (invitado && !RegExp(r'^\d{10}$').hasMatch(telefono)) {
      aviso = 'El teléfono debe contener 10 dígitos.';
    } else if (invitado && correo.isNotEmpty &&
        (correo.length > 150 || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(correo))) {
      aviso = 'Ingresa un correo válido.';
    } else if (invitado && (marcaInvitado == null || modelo.isEmpty ||
        anio == null || anio < 1900 || anio > DateTime.now().year + 1 ||
        descripcion.length > 150)) {
      aviso = 'Completa los datos del vehículo correctamente.';
    } else if (!invitado && vehiculoId == null) {
      aviso = 'Selecciona un vehículo.';
    } else if (seleccionados.isEmpty) {
      aviso = 'Selecciona al menos un servicio.';
    } else if (fecha == null || hora == null) {
      aviso = 'Selecciona una fecha y hora.';
    } else if (!DateTime(
      fecha!.year, fecha!.month, fecha!.day,
      hora!.hour, hora!.minute,
    ).isAfter(DateTime.now())) {
      aviso = 'Selecciona una fecha y hora futuras.';
    }

    if (aviso != null) {
      mostrarAviso(context, aviso);
      return;
    }

    setState(() => guardando = true);

    try {
      final respuesta = await enviar(
        invitado ? 'citas/invitado' : 'citas',
        {
          if (invitado) ...{
            'cliente': nombre,
            'telefono': telefono,
            'correo': correo,
            'vehiculo': descripcion,
            'categoria': marcaInvitado,
          } else
            'vehiculoId': vehiculoId,
          'serviciosIds': seleccionados.toList(),
          'fecha': fechaTexto,
          'hora': horaTexto,
        },
      );

      if (!mounted) return;
      final folio = respuesta['id'];

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text('¡Cita agendada!'),
            content: Text(
              'Tu reservación se realizó correctamente.\n'
              '${folio != null ? 'Folio: #$folio\n' : ''}'
              'Fecha: $fechaTexto\nHora: $horaTexto'
              '${invitado ? '\nConserva tu folio para futuras consultas con el negocio.' : ''}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(invitado ? 'Volver a Inicio' : 'Ver mis citas'),
              ),
            ],
          ),
        ),
      );

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context, invitado ? '/home' : '/mis-citas', (_) => false,
      );
    } catch (e) {
      if (mounted) mostrarAviso(context, mensajeError(e));
    } finally {
      if (mounted) setState(() => guardando = false);
    }
  }

  // PANTALLA PRINCIPAL

  @override
  Widget build(BuildContext context) {
    final invitado = !context.watch<AuthProvider>().isLoggedIn;

    return PopScope(
      canPop: !guardando,
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          title: const Text('Agendar cita'),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
        ),
        body: SafeArea(
          child: cargando
                  ? const Center(
                      child: CircularProgressIndicator(color: rojo),
                    )
                  : error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(error!),
                              TextButton(
                                onPressed: cargarDatos,
                                child: const Text('Reintentar'),
                              ),
                            ],
                          ),
                        )
                      : AbsorbPointer(
                          absorbing: guardando,
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              texto('Reserva tu servicio', size: 26, bold: true),
                              texto(
                                'Personaliza el cuidado de tu vehículo.',
                                color: Colors.grey,
                                size: 13,
                              ),
                              const SizedBox(height: 20),
                              if (invitado) ...[
                                seccionContacto(),
                                seccionVehiculoInvitado(),
                              ] else
                                seccionVehiculos(),
                              seccionServicios('paquete', invitado ? '03. Paquetes' : '02. Paquetes'),
                              seccionServicios('extra', invitado ? '04. Servicios extras' : '03. Servicios extras'),
                              seccionFechaHora(invitado),
                              resumen(),
                            ],
                          ),
                        ),
        ),
        bottomNavigationBar:
            !cargando && error == null
                ? SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: rojo,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(52),
                        ),
                        onPressed: guardando ? null : confirmarCita,
                        icon: const Icon(Icons.event_available),
                        label: Text(
                          guardando ? 'Agendando...' : 'Confirmar reservación',
                        ),
                      ),
                    ),
                  )
                : null,
      ),
    );
  }

  // SECCIONES DEL FORMULARIO

  Widget seccion(String titulo, IconData icono, List<Widget> hijos) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icono, color: rojo),
                const SizedBox(width: 10),
                Expanded(child: texto(titulo, size: 16, bold: true)),
              ],
            ),
            const SizedBox(height: 12),
            ...hijos,
          ],
        ),
      ),
    );
  }

  Widget seccionVehiculos() => seccion(
        '01. Tu vehículo',
        Icons.directions_car_outlined,
        [
          if (vehiculos.isEmpty)
            texto('No tienes vehículos registrados.', color: Colors.grey),

          ...vehiculos.map((v) {
            final id = int.tryParse('${v['id']}');

            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                vehiculoId == id
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: vehiculoId == id ? rojo : Colors.grey,
              ),
              title: texto('${v['descripcion']}', bold: true),
              subtitle: Text('${v['categoria']}'),
              onTap: () => setState(() => vehiculoId = id),
            );
          }),

          TextButton.icon(
            onPressed: registrarVehiculo,
            icon: const Icon(Icons.add, color: rojo),
            label: texto('Registrar vehículo', color: rojo),
          ),
        ],
      );

  Widget seccionServicios(String tipo, String titulo) {
    final lista = servicios.where((s) => s['tipo'] == tipo).toList();

    return seccion(
      titulo,
      tipo == 'paquete'
          ? Icons.inventory_2_outlined
          : Icons.auto_awesome_outlined,
      [
        if (lista.isEmpty)
          texto('No hay servicios disponibles.', color: Colors.grey),

        ...lista.map((s) {
          final id = '${s['id']}';

          return CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            activeColor: rojo,
            value: seleccionados.contains(id),
            title: texto('${s['nombre']}', bold: true),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                texto('${s['descripcion'] ?? ''}', size: 12),
                texto(
                  '${dinero(numero(s['precio']))} · ${s['minutos']} min',
                  color: rojo,
                  bold: true,
                ),
              ],
            ),
            onChanged: (valor) => setState(() {
              if (valor == true) {
                seleccionados.add(id);
              } else {
                seleccionados.remove(id);
              }
            }),
          );
        }),
      ],
    );
  }

  Widget seccionFechaHora(bool invitado) => seccion(
        invitado ? '05. Fecha y hora' : '04. Fecha y hora',
        Icons.calendar_month_outlined,
        [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text(fechaTexto),
            trailing: const Icon(Icons.chevron_right),
            onTap: seleccionarFecha,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.access_time),
            title: Text(horaTexto),
            trailing: const Icon(Icons.chevron_right),
            onTap: seleccionarHora,
          ),
          texto(
            'La disponibilidad se comprobará al confirmar.',
            color: Colors.grey,
            size: 11,
          ),
        ],
      );

  Widget resumen() => tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            texto(
              'Resumen de reservación',
              color: Colors.white,
              size: 17,
              bold: true,
            ),
            const SizedBox(height: 14),

            ...elegidos.map((s) => filaResumen(
              '${s['nombre']}', dinero(numero(s['precio'])),
            )),

            filaResumen('Duración estimada', '$minutos min'),
            const Divider(color: Colors.white24),
            filaResumen('Total estimado', dinero(total), grande: true),
          ],
        ),
        color: const Color(0xFF292D2C),
      );

  Widget filaResumen(String titulo, String valor, {bool grande = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: texto(titulo, color: Colors.white70, bold: grande),
          ),
          texto(
            valor,
            color: Colors.white,
            size: grande ? 23 : 13,
            bold: grande,
          ),
        ],
      ),
    );
  }

  Widget entrada(
    TextEditingController controlador,
    String titulo, {
    TextInputType? teclado,
    int? limite,
    bool soloNumeros = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controlador,
      decoration: campo(titulo),
      keyboardType: teclado,
      maxLength: limite,
      inputFormatters: soloNumeros
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
    ),
  );

  Widget seccionContacto() => seccion(
    '01. Datos de contacto',
    Icons.person_outline,
    [
      entrada(nombreCtrl, 'Nombre completo', limite: 100),
      entrada(telefonoCtrl, 'Teléfono', teclado: TextInputType.phone,
          limite: 10, soloNumeros: true),
      entrada(correoCtrl, 'Correo (opcional)',
          teclado: TextInputType.emailAddress, limite: 150),
    ],
  );

  Widget seccionVehiculoInvitado() => seccion(
    '02. Tu vehículo',
    Icons.directions_car_outlined,
    [
      DropdownButtonFormField<String>(
        initialValue: marcaInvitado,
        isExpanded: true,
        decoration: campo('Marca'),
        items: marcas.map((m) => DropdownMenuItem(
          value: m, child: Text(m),
        )).toList(),
        onChanged: (v) => setState(() => marcaInvitado = v),
      ),
      const SizedBox(height: 12),
      entrada(modeloCtrl, 'Modelo', limite: 100),
      entrada(anioCtrl, 'Año', teclado: TextInputType.number,
          limite: 4, soloNumeros: true),
    ],
  );
}
