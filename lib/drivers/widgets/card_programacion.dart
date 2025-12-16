import 'package:app_transportes_unap_conductor/drivers/models/programacion_models.dart';
import 'package:app_transportes_unap_conductor/students/models/route_models.dart';
import 'package:flutter/material.dart';

class CardProgramacion extends StatefulWidget {
  final ProgramacionModel programacion;
  final RouteModel ruta;
  final Function(ProgramacionModel, Map<String, dynamic>)? onIniciarRuta;
  final VoidCallback? onFinalizarRuta;
  final Function(ProgramacionModel, RouteModel)? onAutoSchedule;
  final bool isRutaEnProgreso;
  final bool isAutoScheduled; // Estado de la autoprogramación
  final Function(ProgramacionModel prog)? onAutoCancelSchedule; // Cancelar

  const CardProgramacion({
    super.key,
    required this.programacion,
    required this.ruta,
    this.onIniciarRuta,
    this.onFinalizarRuta,
    this.onAutoSchedule,
    required this.isRutaEnProgreso,
    required this.isAutoScheduled,
    this.onAutoCancelSchedule,
  });

  @override
  State<CardProgramacion> createState() => _CardProgramacionState();
}

class _CardProgramacionState extends State<CardProgramacion> {
  late Future<Map<String, dynamic>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _fetchDataFromReferences();
  }

  Future<Map<String, dynamic>> _fetchDataFromReferences() async {
    final rutaDoc = await widget.programacion.rutaId.get();
    final vehiculoDoc = await widget.programacion.vehiculoId.get();

    return {
      'rutaNombre': rutaDoc.data()?['nombre'] ?? 'Ruta Desconocida',
      'placaBus': vehiculoDoc.data()?['placa'] ?? 'Sin Placa',
    };
  }

  bool _isHoraEnRango(Map<String, dynamic> horarioMap) {
    final now = DateTime.now();
    final int nowMinutes = now.hour * 60 + now.minute;

    final inicioString = horarioMap['inicio'] as String;
    final List<String> inicioParts = inicioString.split(':');
    final int inicioMinutes = int.parse(inicioParts[0]) * 60 + int.parse(inicioParts[1]);

    final finString = horarioMap['fin'] as String;
    final List<String> finParts = finString.split(':');
    final int finMinutes = int.parse(finParts[0]) * 60 + int.parse(finParts[1]);

    return nowMinutes >= inicioMinutes && nowMinutes <= finMinutes;
  }

  Widget _buildDetailBox(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _futureData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            elevation: 3,
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Text('Error al cargar la información: ${snapshot.error}'),
          );
        }

        final String nombreRuta = snapshot.data!['rutaNombre'];
        final String placaBus = snapshot.data!['placaBus'];

        return Card(
          elevation: 3,
          margin: const EdgeInsets.only(bottom: 15),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ruta asignada: $nombreRuta', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('Placa de bus asignado: $placaBus', style: TextStyle(color: Colors.grey[600])),

                if (widget.programacion.esRecurrente)
                  Text('Días: ${widget.programacion.diasOperacion?.join(', ')}', style: TextStyle(color: Colors.grey[600])),

                if (widget.programacion.esRecurrente == false)
                  Text('Fecha inicio: ${widget.programacion.fechaInicioVigencia?.toDate().toString()}', style: TextStyle(color: Colors.grey[600])),
                if (widget.programacion.esRecurrente == false)
                  Text('Fecha Fin: ${widget.programacion.fechaFinVigencia?.toDate().toString()}', style: TextStyle(color: Colors.grey[600])),

                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Horarios Programados', 
                      style: TextStyle(fontWeight: FontWeight.bold)
                    ),
/*
                    if (!widget.isRutaEnProgreso) 
                      ElevatedButton(
                        onPressed: () {
                          if (widget.isAutoScheduled) {
                            // Si está activo, lo desactiva (CANCELAR)
                            widget.onAutoCancelSchedule!(widget.programacion);
                          } else {
                            // Si está inactivo, lo activa (PROGRAMAR)
                            widget.onAutoSchedule!(widget.programacion, widget.ruta);
                          }
                        },
                        // Estilo del Botón (Color según el estado)
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.isAutoScheduled
                              ? Colors.green.shade600 // 🟢 Activo (PROGRAMADO)
                              : Colors.red.shade600, // 🔴 Inactivo (PROGRAMAR)
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row( // 👈 CAMBIO CLAVE: Usar Row para el ícono y texto
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              widget.isAutoScheduled ? Icons.settings_rounded : Icons.schedule, // Icono de engranaje (configuración) o reloj
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              // Texto que cambia según el estado
                              widget.isAutoScheduled ? 'PROGRAMADO' : 'PROGRAMAR',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),*/
                  ],
                ),
          const SizedBox(height: 8),
                Column(
         children: widget.programacion.horario!.map((horarioMap) {
          final bool isHorarioValido = _isHoraEnRango(horarioMap);
          final bool isBotonHabilitado = !widget.isRutaEnProgreso && isHorarioValido && !widget.isAutoScheduled;

          return Padding(
           padding: const EdgeInsets.symmetric(vertical: 4.0),
           child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
             
             Expanded( 
              child: Row(
               children: [
                Expanded( 
                 flex: 2,
                 child: Text(
                  horarioMap['periodo'] ?? 'Mañana',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis, // Recorta si es demasiado largo
                 ),
                ),
                
                Expanded( // 👈 2. Tiempos: ocupa 3 partes del espacio flexible
                 flex: 3,
                 child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, // Alineación de los tiempos
                  children: [
                   Text('Inicio: ${horarioMap['inicio']}'),
                   Text('Fin: ${horarioMap['fin']}'),
                  ],
                 ),
                ),
               ],
              ),
             ),
             
             // El ElevatedButton mantiene su tamaño
             ElevatedButton(
              onPressed: isBotonHabilitado
                ? () {
                  if (_isHoraEnRango(horarioMap)) {
                   widget.onIniciarRuta!(widget.programacion, horarioMap);
                  } else {
                   ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                     content: Text('El horario ya ha expirado. Por favor, reinicie la pantalla.'),
                    ),
                   );
                  }
                 }
                : null,
              child: const Text('Iniciar', style: TextStyle(fontSize: 12)),
             ),
            ],
           ),
          );
         }).toList(),
        ), 

              ],
            ),
          ),
        );
      },
    );
  }
}