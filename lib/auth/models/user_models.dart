// lib/auth/models/user_models.dart (Actualizado)

import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String nombres;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final String? oficina;
  final bool notificacionPersonalizada;
  final bool mostrarFavoritosPrimero;
  final DocumentReference<Map<String, dynamic>> rolRef;
  final DocumentReference<Map<String, dynamic>> estadoRef;
  final DateTime fechaCreacion;
  final bool termminosAcceptados;

  UserModel({
    required this.uid,
    required this.email,
    required this.nombres,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    this.oficina,
    required this.notificacionPersonalizada,
    required this.mostrarFavoritosPrimero,
    required this.rolRef, // Ahora es una referencia
    required this.fechaCreacion,
    required this.termminosAcceptados,
    required this.estadoRef, // Ahora es una referencia
  });

  // Método para crear un objeto UserModel desde un documento de Firestore
  factory UserModel.fromFirestore(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      email: data['correo'] as String,
      nombres: data['nombres'] as String,
      apellidoPaterno: data['apellido_paterno'] as String,
      apellidoMaterno: data['apellido_materno'] as String,
      oficina: data['oficina'] as String?,
      notificacionPersonalizada: data['notificacion_personalizada'] as bool,
      mostrarFavoritosPrimero: data['mostrar_favoritos_primero'] as bool,
      // Castear a DocumentReference al leer
      rolRef: data['rol_ref'] as DocumentReference<Map<String, dynamic>>,
      fechaCreacion: (data['fecha_creacion'] as Timestamp).toDate(), // Usar Timestamp
      termminosAcceptados: data['terminos'] as bool? ?? false,
      estadoRef: data['estado_ref'] as DocumentReference<Map<String, dynamic>>,
    );
  }
  // Método para convertir el objeto UserModel a un Map para Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'correo': email,
      'nombres': nombres,
      'apellido_paterno': apellidoPaterno,
      'apellido_materno': apellidoMaterno,
      'oficina': oficina,
      'notificacion_personalizada': notificacionPersonalizada,
      'mostrar_favoritos_primero': mostrarFavoritosPrimero,
      'rol_ref': rolRef, // Guardar la referencia directamente
      'fecha_creacion': Timestamp.fromDate(fechaCreacion),
      'terminos': false,
      'estado_ref': estadoRef, // Guardar la referencia directamente
    };
  }
}