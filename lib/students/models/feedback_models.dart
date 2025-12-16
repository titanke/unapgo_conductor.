import 'dart:ffi';

import 'package:cloud_firestore/cloud_firestore.dart';

class FeedbackModel {
  final String id;
  final int tiempoEspera;
  final String sugerencias;
  final DateTime fechaEnvio;
  final String usuarioId;

  FeedbackModel({
    required this.id,
    required this.tiempoEspera,
    required this.sugerencias,
    required this.fechaEnvio,
    required this.usuarioId,
  });

  factory FeedbackModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return FeedbackModel(
      id: doc.id,
      tiempoEspera: data['tiempo_espera'] as int,
      sugerencias: data['sugerencias'] as String,
      fechaEnvio: (data['fecha_envio'] as Timestamp).toDate(),
      usuarioId: data['usuario_id'] as String,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'tiempo_espera': tiempoEspera,
      'sugerencias': sugerencias,
      'fecha_envio': fechaEnvio,
      'usuario_id': usuarioId,
    };
  }
}