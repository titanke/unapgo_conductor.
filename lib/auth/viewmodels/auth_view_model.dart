import 'package:app_transportes_unap_conductor/auth/models/user_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthViewModel {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance; 

  Future<void> registerUser({
    required String email,
    required String password,
    required String nombres,
    required String apellidoPaterno,
    required String apellidoMaterno,
    required String rolId,
    required String carreraId,
  }) async {
    try {
      // 1. Crear el usuario en Firebase Authentication
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCredential.user!.uid;

      // 2. Obtener las referencias de rol, carrera y estado
      final rolRef = _firestore.collection('roles').doc(rolId);
      final estadoRef = _firestore.collection('estados').doc('activo'); // Asumiendo un estado 'activo' por defecto

      // 3. Crear el objeto UserModel
      final newUser = UserModel(
        uid: uid,
        email: email,
        nombres: nombres,
        apellidoPaterno: apellidoPaterno,
        apellidoMaterno: apellidoMaterno,
        rolRef: rolRef,
        estadoRef: estadoRef,
        oficina: null, // O el valor que corresponda
        notificacionPersonalizada: true, // O el valor por defecto
        mostrarFavoritosPrimero: true, // O el valor por defecto
        fechaCreacion: DateTime.now(),
        termminosAcceptados: false
      );

      // 4. Guardar los datos del usuario en Firestore
      await _firestore.collection('usuarios').doc(uid).set(newUser.toFirestore());
      
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        throw 'La contraseña proporcionada es demasiado débil.';
      } else if (e.code == 'email-already-in-use') {
        throw 'Ya existe una cuenta para ese correo electrónico.';
      } else {
        throw 'Error de autenticación: ${e.message}';
      }
    } catch (e) {
      throw 'Ocurrió un error inesperado al registrar el usuario: $e';
    }
  }

}

