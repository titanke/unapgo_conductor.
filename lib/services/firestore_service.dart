// lib/services/firestore_service.dart

import 'dart:async';
import 'dart:math';

import 'package:app_transportes_unap_conductor/auth/models/user_models.dart';
import 'package:app_transportes_unap_conductor/drivers/models/programacion_models.dart';
import 'package:app_transportes_unap_conductor/students/models/route_models.dart';
import 'package:app_transportes_unap_conductor/utils/service_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:geolocator/geolocator.dart'; 
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';


class ProgramacionDetallada {
  final ProgramacionModel programacion;
  final RouteModel ruta;

  ProgramacionDetallada({
    required this.programacion,
    required this.ruta,
  });
}

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance; // Instancia de FirebaseAuth

  Future<void> initializeDefaultData() async {
    final rolesCollection = _firestore.collection('roles');
    await rolesCollection.doc('estudiante').set({'nombre_rol': 'Estudiante'});
    await rolesCollection.doc('conductor').set({'nombre_rol': 'conductor'});
    await rolesCollection.doc('administrador').set({'nombre_rol': 'Administrador'});

    final estadosCollection = _firestore.collection('estados');
    await estadosCollection.doc('activo').set({'nombre_estado': 'Activo'});
    await estadosCollection.doc('inactivo').set({'nombre_estado': 'Inactivo'});

    final carrerasCollection = _firestore.collection('carreras');
    await carrerasCollection.doc('ing_sistemas').set({'nombre_carrera': 'Ingeniería de Sistemas'});
    await carrerasCollection.doc('medicina').set({'nombre_carrera': 'Medicina'});
  }

  Future<List<Map<String, dynamic>>> getRoles() async {
    final snapshot = await _firestore.collection('roles').get();
    return snapshot.docs.map((doc) => {'id': doc.id, 'nombre': doc['nombre_rol']}).toList();
  }

  Future<List<Map<String, dynamic>>> getCarreras() async {
    final snapshot = await _firestore.collection('carreras').get();
    return snapshot.docs.map((doc) => {'id': doc.id, 'nombre': doc['nombre_carrera']}).toList();
  }

  Future<List<Map<String, dynamic>>> getEstados() async {
    final snapshot = await _firestore.collection('estados').get();
    return snapshot.docs.map((doc) => {'id': doc.id, 'nombre': doc['nombre_estado']}).toList();
  }

  
  String get currentUserId {
    return _auth.currentUser?.uid ?? _generateAnonymousUserId();
  }

  String _generateAnonymousUserId() {
    // Genera un ID de usuario anónimo simple (para pruebas o usuarios no logueados)
    return 'anon_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(10000)}';
  }


  Future<UserModel?> getUserData(String userId) async {
    try {
      final docSnapshot = await _firestore.collection('usuarios').doc(userId).get();
      if (docSnapshot.exists) {
        return UserModel.fromFirestore(docSnapshot.data()!, docSnapshot.id);
      }
      return null;
    } catch (e) {
      print("Error al obtener datos del usuario: $e");
      return null;
    }
  }

  Stream<UserModel?> getUserStream(String userId) {
    return _firestore
        .collection('usuarios')
        .doc(userId)
        .snapshots()
        .map((docSnapshot) {
      if (docSnapshot.exists) {
        return UserModel.fromFirestore(docSnapshot.data()!, docSnapshot.id);
      }
      return null;
    });
  }

  Future<UserModel> getUser(String userId) async {
    final doc = await _firestore.collection('usuarios').doc(userId).get();
    if (!doc.exists) {
      throw Exception('Usuario no encontrado');
    }
    return UserModel.fromFirestore(doc.data()!, doc.id);
  }

    Future<void> updateUserTermsAccepted(String userId) async {
    try {
      // Obtén la referencia al documento del usuario.
      // Asegúrate de que la colección 'usuarios' y el documento 'userId'
      // sean los correctos en tu base de datos.
      final userRef = _firestore.collection('usuarios').doc(userId);

      // Actualiza el campo 'termsAccepted' a true.
      await userRef.update({
        'terminos': true,
      });

    } catch (e) {
      print('Error al actualizar los términos del usuario: $e');
      rethrow; // Relanza la excepción para que pueda ser manejada en el UI si es necesario.
    }
  }
  // CONDUCTOR
  Future<List<ProgramacionDetallada>> getProgramacionesDelConductor() async {
    final user = _auth.currentUser;

    if (user == null) {
      print("DEBUG: No hay un usuario logueado. Retornando lista vacía.");
      return [];
    }

    final conductorId = user.uid;

    final DateTime now = DateTime.now();
    final DateTime inicioDeHoy = DateTime(now.year, now.month, now.day);
    final Timestamp inicioDeHoyTimestamp = Timestamp.fromDate(inicioDeHoy);


    try {
      final DocumentReference conductorRef =
          _firestore.collection('usuarios').doc(conductorId);
      final estadoActivoRef = _firestore.collection('estados').doc('activo');

      final querySnapshot = await _firestore
          .collection('programacion')
          .where('conductor_id', isEqualTo: conductorRef)
          .where('estado_id', isEqualTo: estadoActivoRef) // ✅ Solo activas
          .get();

      final programacionesValidas = <ProgramacionModel>[];
      for (var doc in querySnapshot.docs) {
        final data = doc.data();

        final bool esRecurrente = data['es_recurrente'] ?? false;
        final Timestamp? fechaInicio = data['fecha_inicio_vigencia'];
        final Timestamp? fechaFin = data['fecha_fin_vigencia'];

        final cumpleCondicion = esRecurrente ||
            ((fechaInicio != null &&
                    fechaInicio.compareTo(inicioDeHoyTimestamp) <= 0) &&
                (fechaFin != null && fechaFin.compareTo(inicioDeHoyTimestamp) >= 0));

        if (cumpleCondicion) {
          programacionesValidas.add(ProgramacionModel.fromFirestore(doc));
        }
      }

      // Lanzar todas las consultas de rutas en paralelo
      final rutasSnapshots = await Future.wait(
        programacionesValidas.map((p) => p.rutaId.get()),
      );

      final puntosRutaCounts = await Future.wait(
        rutasSnapshots.map((rutaSnapshot) async {
          final puntosRutaSnap = await rutaSnapshot.reference
              .collection('puntos_ruta')
              .get();
          return puntosRutaSnap.size; // número de documentos
        }),
      );

      // Construir lista de ProgramacionDetallada
      final programacionesDetalladas = <ProgramacionDetallada>[];
      for (int i = 0; i < programacionesValidas.length; i++) {
        final rutaSnapshot = rutasSnapshots[i];
        final ruta = RouteModel.fromFirestore(rutaSnapshot);

        final rutaConParaderos = ruta.copyWith(
          totalParaderos: puntosRutaCounts[i],
        );

        programacionesDetalladas.add(ProgramacionDetallada(
          programacion: programacionesValidas[i],
          ruta: rutaConParaderos,
        ));
      }

      return programacionesDetalladas;

    } catch (e, st) {
      print("DEBUG: ERROR al obtener las programaciones del conductor: $e");
      print(st);
      return [];
    }
  }


  final DatabaseReference databaseRef = FirebaseDatabase.instance.ref('bus_activo');

  Future<void> iniciarSeguimientoDeRuta(ProgramacionModel programacion) async {
    final vehiculoDoc = await programacion.vehiculoId.get();
    final vehiculoData = vehiculoDoc.data() as Map<String, dynamic>;
    final String placa = vehiculoData['placa'];
    final int capacidad = vehiculoData['capacidad'];
    final Position posicionInicial = await Geolocator.getCurrentPosition();
    final List<DocumentSnapshot> paraderosEnRuta = await getParaderosDeRuta(programacion.rutaId);

    Map<String, dynamic> primerParaderoInfo = {};
    if (paraderosEnRuta.isNotEmpty) {
      final paraderoRef = (paraderosEnRuta.first.data() as Map<String, dynamic>)['paradero_id'] as DocumentReference;
      final paraderoDoc = await paraderoRef.get();
      
      final paraderoData = paraderoDoc.data() as Map<String, dynamic>;

      primerParaderoInfo = {
        'nombre': paraderoData['nombre'],
        'latitud': paraderoData['latitud'],
        'longitud': paraderoData['longitud'],
      };
    }

    final Map<String, dynamic> datosBus = {
      'ultima_latitud': posicionInicial.latitude,
      'ultima_longitud': posicionInicial.longitude,
      'velocidad_actual': posicionInicial.speed,
      'conductor_id_actual': programacion.conductorId.path,
      'placa': placa,
      'capacidad': capacidad,
      'ruta_id_actual': programacion.rutaId.path,
      'ultima_fecha_ubicacion': ServerValue.timestamp,
      'paraderos_recorridos': 0,
      'paraderos_totales': paraderosEnRuta.length, 
      'proximo_paradero_nombre': primerParaderoInfo['nombre'],
      'proximo_paradero_latitud': primerParaderoInfo['latitud'],
      'proximo_paradero_longitud': primerParaderoInfo['longitud'],
      'vueltas': 0,
      'vueltas_totales': programacion.vueltas,
    };

    await databaseRef.child(programacion.vehiculoId.id).set(datosBus);

    await programacion.rutaId.update({
      'buses_activos': FieldValue.increment(1),
    });


    final paraderosJson = paraderosEnRuta.map((p) {
      final data = p.data() as Map<String, dynamic>;
      return {
        "orden": data['orden'] ,
        "id": p.id,
        "paradero_id": (data['paradero_id'] as DocumentReference).id,
      };
    }).toList();


    await crearRegistroHistorial(programacion);


    final serviceManager = ServiceManager();

   
    await serviceManager.sendEvent("iniciar_actualizacion", {
      "busId": programacion.vehiculoId.id,
      "paraderosJson": paraderosJson,
      "historialId": _registroHistorialId,

    });

  }

  StreamSubscription<Position>? _positionSubscription;
  
  double calcularDistancia(double lat1, double lon1, double lat2, double lon2) {
    // Geolocator ya tiene una función para esto
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  String? _registroHistorialId;
  final DatabaseReference historialRef = FirebaseDatabase.instance.ref('historial_rutas');

  Future<void> finalizarSeguimientoDeRuta(String busId, DocumentReference rutaId) async {
    await databaseRef.child(busId).remove();

    await rutaId.update({
      'buses_activos': FieldValue.increment(-1),
    });

    final serviceManager = ServiceManager();
    await serviceManager.sendEvent("stop_service", {});

  }

  // En tu servicio

  // Variable para guardar el ID del registro de historial
  final String _historialActivoKey = 'historialActivoId';

  Future<void> crearRegistroHistorial(ProgramacionModel programacion) async {
    try {
      final newRegistroRef = historialRef.push();
      _registroHistorialId = newRegistroRef.key;

      final prefs = await SharedPreferences.getInstance();
        final String? generatedKey = newRegistroRef.key;
        if (generatedKey != null) {
            await prefs.setString(_historialActivoKey, generatedKey);
            print("DEBUG: Historial ID persistido en SharedPreferences: $generatedKey");
        }

      // --- Consultar datos relacionados ---
      // 1. Conductor
      final conductorSnap = await programacion.conductorId.get();
      final conductorData = conductorSnap.data();
      final String conductorNombre =
          conductorData != null
              ? "${conductorData['nombres'] ?? ''} ${conductorData['apellido_paterno'] ?? ''}".trim()
              : "Desconocido";

      // 2. Vehículo
      final vehiculoSnap = await programacion.vehiculoId.get();
      final vehiculoData = vehiculoSnap.data();
      final String placaVehiculo =
          vehiculoData != null ? (vehiculoData['placa'] ?? 'Sin placa') : "Desconocido";

      // 3. Ruta
      final rutaSnap = await programacion.rutaId.get();
      final rutaData = rutaSnap.data();
      final String nombreRuta =
          rutaData != null ? (rutaData['nombre'] ?? 'Sin nombre') : "Desconocida";

      // --- Construir el registro ---
      final Map<String, dynamic> datosRegistro = {
        'conductor_id': programacion.conductorId.path,
        'conductor_nombre': conductorNombre,
        'vehiculo_id': programacion.vehiculoId.path,
        'vehiculo_placa': placaVehiculo,
        'ruta_id': programacion.rutaId.path,
        'ruta_nombre': nombreRuta,
        'fecha_hora_inicio': ServerValue.timestamp,
        'fecha_hora_fin': null,
        'vueltas': 0,
      };

      await newRegistroRef.set(datosRegistro);

      print("DEBUG: Registro historial creado correctamente");

    } catch (e, st) {
      print("DEBUG: ERROR al crear registro historial: $e");
      print(st);
    }
  }

  Future<void> actualizarRegistroHistorial() async {
      final prefs = await SharedPreferences.getInstance();
      
      // 🟢 PASO CLAVE 2: Intentar cargar el ID persistido (para el callback de alarma)
      final String? autoHistorialId = prefs.getString(_historialActivoKey);
      
      // Determinar qué ID usar: el de la instancia (UI) o el persistido (Background)
      final String? targetHistorialId = _registroHistorialId ?? autoHistorialId;
      
      if (targetHistorialId != null) {
          await historialRef.child(targetHistorialId).update({
              'fecha_hora_fin': ServerValue.timestamp,
          });
          
          // 🟢 PASO CLAVE 3: Limpiar el ID persistido tras la finalización
          if (autoHistorialId != null) {
              await prefs.remove(_historialActivoKey);
          }
          
          print("DEBUG: Historial $targetHistorialId actualizado con hora de fin.");
          
      } else {
          print("DEBUG: ERROR - No se encontró historial ID activo para finalizar.");
      }
  }

  //auto inicio rutas 
  Future<void> autoInicarTrackingBase(ProgramacionModel programacion) async {
      final vehiculoDoc = await programacion.vehiculoId.get();
      final vehiculoData = vehiculoDoc.data() as Map<String, dynamic>;
      final String placa = vehiculoData['placa'];
      final int capacidad = vehiculoData['capacidad'];
      final Position posicionInicial = await Geolocator.getCurrentPosition();
      final List<DocumentSnapshot> paraderosEnRuta = await getParaderosDeRuta(programacion.rutaId);

      Map<String, dynamic> primerParaderoInfo = {};
      if (paraderosEnRuta.isNotEmpty) {
        final paraderoRef = (paraderosEnRuta.first.data() as Map<String, dynamic>)['paradero_id'] as DocumentReference;
        final paraderoDoc = await paraderoRef.get();
        final paraderoData = paraderoDoc.data() as Map<String, dynamic>;
        primerParaderoInfo = {
          'nombre': paraderoData['nombre'],
          'latitud': paraderoData['latitud'],
          'longitud': paraderoData['longitud'],
        };
      }

      // 2. Crear/Actualizar datos del bus activo en Realtime Database
      final Map<String, dynamic> datosBus = {
          'ultima_latitud': posicionInicial.latitude,
          'ultima_longitud': posicionInicial.longitude,
          'velocidad_actual': posicionInicial.speed,
          'conductor_id_actual': programacion.conductorId.path,
          'placa': placa,
          'capacidad': capacidad,
          'ruta_id_actual': programacion.rutaId.path,
          'ultima_fecha_ubicacion': ServerValue.timestamp,
          'paraderos_recorridos': 0,
          'paraderos_totales': paraderosEnRuta.length,
          'proximo_paradero_nombre': primerParaderoInfo['nombre'],
          'proximo_paradero_latitud': primerParaderoInfo['latitud'],
          'proximo_paradero_longitud': primerParaderoInfo['longitud'],
          'vueltas': 0,
          'vueltas_totales': programacion.vueltas,
      };
      await databaseRef.child(programacion.vehiculoId.id).set(datosBus);

      // 3. Actualizar la ruta activa
      await programacion.rutaId.update({
          'buses_activos': FieldValue.increment(1),
      });
      
      await crearRegistroHistorial(programacion); 
  }


  // 🟢 2. FUNCIÓN DE ORQUESTACIÓN QUE EL CALLBACK LLAMA
  // Esta función prepara los datos y lanza el servicio de fondo.
  Future<void> autoStartServiceAndTracking(ProgramacionModel programacion) async {
      
      // 1. Ejecutar la base de datos (RTDB, Historial, Firestore)
      await autoInicarTrackingBase(programacion); 

      // 2. Obtener la lista de paraderos en formato JSON para el servicio de fondo
      final List<DocumentSnapshot> paraderosEnRuta = await getParaderosDeRuta(programacion.rutaId);
      
      final paraderosJson = paraderosEnRuta.map((p) {
          final data = p.data() as Map<String, dynamic>;
          return {
              "orden": data['orden'] ,
              "id": p.id,
              "paradero_id": (data['paradero_id'] as DocumentReference).id,
          };
      }).toList();

      // 3. Iniciar el Foreground Service con los datos necesarios
      final serviceManager = ServiceManager(); // Usamos la instancia Singleton

      await serviceManager.sendEvent("iniciar_actualizacion", {
          "busId": programacion.vehiculoId.id,
          "paraderosJson": paraderosJson,
          "historialId": _registroHistorialId, 
      });
  }


  Future<String?> getRoleByUid(String uid) async {
    try {
      final userDoc = await _firestore.collection('usuarios').doc(uid).get();

      if (!userDoc.exists) return null;

      final data = userDoc.data();
      if (data == null) return null;

      final DocumentReference? rolRef = data['rol_ref'];
      if (rolRef == null) return null;

      final rolDoc = await rolRef.get();
      if (!rolDoc.exists) return null;

      final rolData = rolDoc.data() as Map<String, dynamic>?;
      return rolData?['nombre_rol'] as String?;
    } catch (e) {
      print('Error al obtener el rol del usuario: $e');
      return null;
    }
  }

  Future<List<DocumentSnapshot>> getParaderosDeRuta(DocumentReference rutaRef) async {
    final puntosRutaQuery = await rutaRef.collection('puntos_ruta').orderBy('orden').get();
    return puntosRutaQuery.docs;
  }

    Future<ProgramacionModel?> getProgramacionById(String id) async {
    try {
      final docRef = _firestore.collection('programacion').doc(id);

      // 2. Obtiene el snapshot del documento.
      final docSnapshot = await docRef.get();

      if (docSnapshot.exists) {
        return ProgramacionModel.fromFirestore(docSnapshot);
      } else {
        print(">>> No se encontró ninguna programación con el ID: $id");
        return null;
      }
    } catch (e) {
      print(">>> Ocurrió un error al obtener la programación por ID: $e");
      return null;
    }
  }


}

extension on Object {
  void operator [](String other) {}
}