
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:app_transportes_unap_conductor/services/firestore_service.dart';
import 'package:app_transportes_unap_conductor/auth/models/user_models.dart';

class SettingsViewModel extends ChangeNotifier {

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirestoreService _firestoreService;
  String? _userId;

  StreamSubscription? _userStreamSubscription;
  StreamSubscription? _hasNotifyingStopsSubscription;

  SettingsViewModel({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  UserModel? _user;
  bool _hasNotifyingStops = false;

  bool get mostrarFavoritosPrimero => _user?.mostrarFavoritosPrimero ?? false;

  UserModel? get user => _user;
  bool get hasNotifyingStops => _hasNotifyingStops;

  void init(String userId) {
    if (_userId == userId) return; // Evita inicializar si el usuario no ha cambiado
    _userId = userId;
    
    // Cancela las suscripciones anteriores para evitar duplicados
    _userStreamSubscription?.cancel();
    _hasNotifyingStopsSubscription?.cancel();
    
    _userStreamSubscription = _firestoreService.getUserStream(_userId!).listen((user) {
      _user = user;
      notifyListeners();
    });

    _hasNotifyingStopsSubscription = hasNotifyingStopsStream(_userId!).listen((hasStops) {
      _hasNotifyingStops = hasStops;
      notifyListeners();
    });
  }

  void reset() {
    // Cancela las suscripciones y limpia los datos
    _userId = null;
    _user = null;
    _hasNotifyingStops = false;
    _userStreamSubscription?.cancel();
    _hasNotifyingStopsSubscription?.cancel();
    notifyListeners();
  }
  
  // Elimina todas las notificaciones de paraderos para un usuario.
  Future<void> clearAllStopNotifications() async {
    try {
      final querySnapshot = await _firestore
          .collection('notificar_paraderos')
          .where('usuario_id', isEqualTo: _userId)
          .get();
      
      final batch = _firestore.batch();
      for (var doc in querySnapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      print("Error al limpiar notificaciones de paraderos: $e");
    }
  }

    // Obtiene un Stream que emite true si el usuario tiene paraderos con notificaciones activas,
  // y false en caso contrario.
  Stream<bool> hasNotifyingStopsStream(String userId) {
    return _firestore
        .collection('notificar_paraderos')
        .where('usuario_id', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs.isNotEmpty);
  }

  // Actualiza la preferencia de notificaciones del sistema en el documento del usuario.
  Future<void> updateSystemAlertsPreference(bool value) async {
    try {
      await _firestore
          .collection('usuarios')
          .doc(_userId)
          .update({'notificacion_personalizada': value});
    } catch (e) {
      print("Error al actualizar la preferencia de alertas: $e");
    }
  }


    // Actualiza la preferencia de mostrar favoritos primero.
  Future<void> updateShowFavoritesPreference(bool value) async {
    try {
      await _firestore
          .collection('usuarios')
          .doc(_userId)
          .update({'mostrar_favoritos_primero': value});
    } catch (e) {
      print("Error al actualizar la preferencia de favoritos: $e");
    }
  }

  @override
  void dispose() {
    _userStreamSubscription?.cancel();
    _hasNotifyingStopsSubscription?.cancel();
    super.dispose();
  }
}