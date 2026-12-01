import 'package:flutter/material.dart';
import '../widgets/gmv_widgets.dart';

class CatalogoVehiculosScreen extends StatelessWidget {
  const CatalogoVehiculosScreen({super.key});

  static const marcas = [
    'KIA',
    'Ford',
    'Chevrolet',
    'Subaru',
    'Mazda',
    'Volkswagen',
    'Honda',
    'Toyota',
    'Hyundai',
    'Tesla',
  ];

 void agendar(BuildContext context) {
  Navigator.pushNamed(context, '/agendar-cita');
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Catálogo de vehículos'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            encabezadoCatalogo(),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: texto(
                    'Marcas disponibles',
                    size: 19,
                    bold: true,
                  ),
                ),
                texto(
                  '${marcas.length} MARCAS',
                  size: 10,
                  color: Colors.grey,
                  bold: true,
                ),
              ],
            ),

            const SizedBox(height: 16),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: marcas.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 130,
              ),
              itemBuilder: (_, index) => tarjetaMarca(marcas[index]),
            ),

            const SizedBox(height: 24),
            tarjetaAgendar(context),
            const SizedBox(height: 16),
            garantiaGMV(),
          ],
        ),
      ),
    );
  }

  // ENCABEZADO

  Widget encabezadoCatalogo() => tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            texto(
              '● GMV DETAILING SERVICES',
              color: accent,
              size: 11,
              bold: true,
            ),
            const SizedBox(height: 14),
            texto(
              'Expertos en el cuidado de tu vehículo.',
              color: Colors.white,
              size: 25,
              bold: true,
            ),
            const SizedBox(height: 8),
            texto(
              'Conoce las marcas que atendemos.',
              color: Colors.white70,
              size: 13,
            ),
          ],
        ),
        color: dark,
        padding: 20,
      );

  // TARJETA DE MARCA

  Widget tarjetaMarca(String marca) => tarjeta(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            iconoGMV(
              Icons.directions_car_outlined,
              size: 40,
              color: gold,
              fondo: gold.withValues(alpha: 0.08),
            ),
            const SizedBox(height: 10),
            texto(marca, size: 16, bold: true),
            const SizedBox(height: 5),
            texto(
              'Servicio disponible',
              size: 11,
              color: Colors.grey,
            ),
          ],
        ),
        padding: 12,
      );

  // AGENDAR NUEVA CITA

  Widget tarjetaAgendar(BuildContext context) => tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            texto(
              '¿Listo para cuidar tu vehículo?',
              size: 17,
              bold: true,
            ),
            const SizedBox(height: 8),
            texto(
              'Reserva tu próximo servicio con nosotros.',
              size: 13,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            botonGMV(
              'Agendar nueva cita',
              Icons.edit_calendar,
              () => agendar(context),
            ),
          ],
        ),
      );
}
