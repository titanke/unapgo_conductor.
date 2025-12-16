import 'package:cloud_firestore/cloud_firestore.dart';

class StopModel {
  final String id;
  final String nombre;
  final String direccion;
  final double latitud;
  final double longitud;

  StopModel({
    required this.id,
    required this.nombre,
    required this.direccion,
    required this.latitud,
    required this.longitud,
  });

  factory StopModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return StopModel(
      id: doc.id,
      nombre: data['nombre'] as String,
      direccion: data['direccion'] as String,
      latitud: data['latitud'] as double,
      longitud: data['longitud'] as double,
    );
  }
}
