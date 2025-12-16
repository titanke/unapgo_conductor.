import 'package:app_transportes_unap_conductor/students/models/route_models.dart';
import 'package:app_transportes_unap_conductor/students/models/stop_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MapViewModel {
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;
    

    Future<List<StopModel>> getParaderosForRuta(String rutaId) async {
    // 1. Obtener los documentos de la subcolección `puntos_ruta`
    final puntosRutaSnapshot = await _firestore
        .collection('rutas')
        .doc(rutaId)
        .collection('puntos_ruta')
        .orderBy('orden') // Asegura que se devuelvan en el orden correcto
        .get();

    // 2. Extraer las referencias a los paraderos
    final paraderoRefs = puntosRutaSnapshot.docs
        .map((doc) => (doc.data()['paradero_id'] as DocumentReference<Map<String, dynamic>>))
        .toList();

    final List<StopModel> paraderos = [];
    for (var ref in paraderoRefs) {
      final paraderoDoc = await ref.get();
      if (paraderoDoc.exists) {
        paraderos.add(StopModel.fromFirestore(paraderoDoc));
      }
    }
    return paraderos;
  }

  
  Future<List<Map<String, dynamic>>> getRoutesInfoForStop(String stopId) async {
    final List<Map<String, dynamic>> routesInfo = [];

    final rutasSnapshot = await _firestore.collection('rutas').get();

    for (var rutaDoc in rutasSnapshot.docs) {
      final puntosRutaSnapshot = await _firestore
          .collection('rutas')
          .doc(rutaDoc.id)
          .collection('puntos_ruta')
          .where('paradero_id', isEqualTo: _firestore.collection('paraderos').doc(stopId))
          .get();

      if (puntosRutaSnapshot.docs.isNotEmpty) {
        final puntoRutaData = puntosRutaSnapshot.docs.first.data();
        final tipoParaderoRef = puntoRutaData['tipo_paradero_id'] as DocumentReference<Map<String, dynamic>>;
        final tipoParaderoDoc = await tipoParaderoRef.get();
        final tipoParaderoNombre = tipoParaderoDoc.exists ? tipoParaderoDoc.data()!['nombre_tipo'] : 'Desconocido';

        routesInfo.add({
          'route': RouteModel.fromFirestore(rutaDoc),
          'tipo_paradero': tipoParaderoNombre,
        });

      }

    }
    return routesInfo;
  }

  Future<bool> isNotifyingStop(String userId, String stopId) async {
    try {
      final docSnapshot = await _firestore
          .collection('notificar_paraderos')
          .doc('${userId}_$stopId') // Usa un ID combinado para el documento
          .get();
      return docSnapshot.exists;
    } catch (e) {
      print("Error al verificar notificación: $e");
      return false;
    }
  }

  Future<void> toggleStopNotification(String userId, String stopId, bool currentStatus) async {
    final docRef = _firestore.collection('notificar_paraderos').doc('${userId}_$stopId');
    try {
      if (currentStatus) {
        await docRef.delete();
      } else {
        await docRef.set({
          'usuario_id': userId,
          'paradero_id': stopId,
          'fecha_suscripcion': FieldValue.serverTimestamp(), 
        });
      }
    } catch (e) {
      print("Error al alternar notificación: $e");
    }
  }

}

