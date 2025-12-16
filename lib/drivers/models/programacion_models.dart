import 'package:cloud_firestore/cloud_firestore.dart';

class ProgramacionModel {
  final String id;
  final DocumentReference<Map<String, dynamic>> conductorId;
  final DocumentReference<Map<String, dynamic>> vehiculoId;
  final DocumentReference<Map<String, dynamic>> rutaId;
  final List<dynamic>? horario;
  final Timestamp? fechaInicioVigencia;
  final Timestamp? fechaFinVigencia;
  final bool esRecurrente;
  final List<String>? diasOperacion;
  final int vueltas;
  final int? paradasVisitadas;
  final int? vueltaActual;
  final int? tiempoRuta;
  final DocumentReference<Map<String, dynamic>> estadoId;

  ProgramacionModel({
    required this.id,
    required this.conductorId,
    required this.vehiculoId,
    required this.rutaId,
    required this.horario,
    required this.fechaInicioVigencia,
    required this.fechaFinVigencia,
    required this.esRecurrente,
    required this.diasOperacion,
    required this.vueltas,
    required this.paradasVisitadas,
    required this.vueltaActual,
    required this.tiempoRuta,
    required this.estadoId,
  });

  factory ProgramacionModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return ProgramacionModel(
      id: doc.id,
      conductorId: data['conductor_id'] as DocumentReference<Map<String, dynamic>>,
      vehiculoId: data['vehiculo_id'] as DocumentReference<Map<String, dynamic>>,
      rutaId: data['ruta_id'] as DocumentReference<Map<String, dynamic>>,
      horario: data['horarios_seleccionados'],
      fechaInicioVigencia: data['fecha_inicio_vigencia'] as Timestamp?,
      fechaFinVigencia: data['fecha_fin_vigencia'] as Timestamp?,
      esRecurrente: data['es_recurrente'],
      diasOperacion: data['dias_operacion'] != null
          ? List<String>.from(data['dias_operacion'])
          : [],
      vueltas: data['vueltas'],
      paradasVisitadas: data['paradas_visitadas'],
      vueltaActual: data['vuelta_actual'],
      tiempoRuta: data['tiempo_ruta'],
      estadoId: data['estado_id'] as DocumentReference<Map<String, dynamic>>,
    );
  }
}