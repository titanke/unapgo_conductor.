// En students/viewmodels/account_view_model.dart

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:app_transportes_unap_conductor/auth/models/user_models.dart';
import 'package:app_transportes_unap_conductor/services/firestore_service.dart';

class AccountViewModel with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool isLoading = false;
  String? errorMessage;
  UserModel? _user;
  String? _carreraName;
  String? _estadoName;
  StreamSubscription? _userSubscription;

  UserModel? get user => _user;
  String? get carreraName => _carreraName;
  String? get estadoName => _estadoName;

  AccountViewModel();

  void init(String userId) {
    isLoading = true;
    notifyListeners();
    _userSubscription?.cancel();
    _fetchUser(userId);
  }

  void reset() {
    _userSubscription?.cancel();
    _user = null;
    _estadoName = null;
    isLoading = false;
    notifyListeners();
  }

  void _fetchUser(String userId) {
    errorMessage = null; 
    _userSubscription = _firestoreService.getUserStream(userId).listen((userModel) async {
      _user = userModel;
      if (_user != null) {
        _estadoName = await getDocumentField(_user!.estadoRef, 'nombre_estado');
        isLoading = false;
      } else {
      }
      notifyListeners();
    }, onError: (e) {
      errorMessage = 'Error al cargar los datos del usuario: $e';
      isLoading = false;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    super.dispose();
  }

  Future<void> updateProfile({
    required String nombres,
    required String apellidoPaterno,
    required String apellidoMaterno,
  }) async {
    if (_user == null) {
      errorMessage = 'No hay usuario para actualizar.';
      notifyListeners();
      return;
    }

    try {

      await updateUserProfile(
        userId: _user!.uid,
        nombres: nombres,
        apellidoPaterno: apellidoPaterno,
        apellidoMaterno: apellidoMaterno,
      );
    } catch (e) {
      errorMessage = 'Error al actualizar el perfil: $e';
      notifyListeners();
    }
  }

  void signOut() async {
    //final prefs = await SharedPreferences.getInstance();
    //await prefs.clear(); 
    await _auth.signOut();
  }

  Future<String?> getDocumentField(DocumentReference<Map<String, dynamic>> ref, String fieldName) async {
    final doc = await ref.get();
    return doc.data()?[fieldName] as String?;
  }

  Future<void> updateUserProfile({
    required String userId,
    required String nombres,
    required String apellidoPaterno,
    required String apellidoMaterno,
  }) async {
    await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
      'nombres': nombres,
      'apellido_paterno': apellidoPaterno,
      'apellido_materno': apellidoMaterno,
    });
  }
}