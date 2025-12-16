import 'package:cloud_firestore/cloud_firestore.dart';

class RouteModel {
  final String id;
  final String nombre;
  final String color;
  late final String? trazosRuta;
  final String tipoRuta;
  final DocumentReference<Map<String, dynamic>> tipoRutaRef;
  final String estado;
  final DocumentReference<Map<String, dynamic>> estadoRef;
  final int duracionEstimadaMin; 
  final int frecuenciaMin;      
  final int totalParaderos;      
  final List<Map<String, dynamic>> horarios;

  RouteModel({
    required this.id,
    required this.nombre,
    required this.color,
    required this.trazosRuta,
    required this.tipoRuta,
    required this.tipoRutaRef,
    required this.estado,
    required this.estadoRef,
    required this.duracionEstimadaMin,
    required this.frecuenciaMin,    
    required this.horarios,
    required this.totalParaderos,
  });

  factory RouteModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final tipoRutaRef = data['tipo_ruta_id'] as DocumentReference<Map<String, dynamic>>;
    final estadoRef = data['estado_id'] as DocumentReference<Map<String, dynamic>>;
    return RouteModel(
      id: doc.id,
      nombre: data['nombre'] as String,
      color: data['color'] as String,
      trazosRuta: data['trazos_ruta'] as String,
      tipoRuta: tipoRutaRef.id,
      tipoRutaRef: data['tipo_ruta_id'] as DocumentReference<Map<String, dynamic>>,
      estado: estadoRef.id,
      estadoRef: data['estado_id'] as DocumentReference<Map<String, dynamic>>,
      duracionEstimadaMin: data['duracion_estimada_min'] as int? ?? 0, 
      frecuenciaMin: data['frecuencia_min'] as int? ?? 0,            
      // Parsear la lista de mapas para horarios
      horarios: (data['horarios'] as List<dynamic>?)
              ?.map((h) => Map<String, dynamic>.from(h))
              .toList() ??
          [],
      totalParaderos: data['total_paraderos'] as int? ?? 0,          
    );
  }

  RouteModel copyWith({
    String? id,
    String? nombre,
    int? totalParaderos,
  }) {
    return RouteModel(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      totalParaderos: totalParaderos ?? this.totalParaderos,
      color: color ?? this.color,
      trazosRuta: trazosRuta ?? this.trazosRuta,
      tipoRuta: tipoRuta ?? this.tipoRuta,
      tipoRutaRef: tipoRutaRef ?? this.tipoRutaRef,
      estado: estado ?? this.estado,
      estadoRef: estadoRef ?? this.estadoRef,
      duracionEstimadaMin: duracionEstimadaMin ?? this.duracionEstimadaMin,
      frecuenciaMin: frecuenciaMin ?? this.frecuenciaMin,
      horarios: horarios ?? this.horarios,
    );
  }
}