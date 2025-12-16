import 'package:app_transportes_unap_conductor/students/models/stop_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RoutesViewModel {
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;
    
  Future<List<Map<String, dynamic>>> getDetailedRouteStops(String routeId) async {
    final List<Map<String, dynamic>> detailedStops = [];
    try {
      final puntosRutaSnapshot = await _firestore
          .collection('rutas')
          .doc(routeId)
          .collection('puntos_ruta')
          .orderBy('orden')
          .get();

      for (var puntoDoc in puntosRutaSnapshot.docs) {
        final data = puntoDoc.data();
        final paraderoRef = data['paradero_id'] as DocumentReference<Map<String, dynamic>>;
        final tipoParaderoRef = data['tipo_paradero_id'] as DocumentReference<Map<String, dynamic>>;

        final paraderoDoc = await paraderoRef.get();
        final tipoParaderoDoc = await tipoParaderoRef.get();

        StopModel? paradero;
        if (paraderoDoc.exists) {
          paradero = StopModel.fromFirestore(paraderoDoc);
        }

        String tipoParaderoNombre = tipoParaderoDoc.exists
            ? tipoParaderoDoc.data()!['nombre_tipo'] as String
            : 'Desconocido';

        detailedStops.add({
          'paradero': paradero,
          'orden': data['orden'] as int,
          'tipo_paradero_nombre': tipoParaderoNombre,
        });
      }
    } catch (e) {
      print("Error al obtener puntos de ruta detallados: $e");
    }
    return detailedStops;
  }

}

