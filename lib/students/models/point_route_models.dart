import 'package:cloud_firestore/cloud_firestore.dart';

class PointRouteModel {
  final String id;
  final int orden;
  final DocumentReference<Map<String, dynamic>> paraderoRef;
  final DocumentReference<Map<String, dynamic>> tipoParaderoRef;

  PointRouteModel({
    required this.id,
    required this.orden,
    required this.paraderoRef,
    required this.tipoParaderoRef,
  });

  factory PointRouteModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return PointRouteModel(
      id: doc.id,
      orden: data['orden'] as int,
      paraderoRef: data['paradero_id'] as DocumentReference<Map<String, dynamic>>,
      tipoParaderoRef: data['tipo_paradero_id'] as DocumentReference<Map<String, dynamic>>,
    );
  }
}