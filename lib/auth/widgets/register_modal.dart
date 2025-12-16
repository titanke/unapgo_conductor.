import 'package:app_transportes_unap_conductor/auth/viewmodels/auth_view_model.dart';
import 'package:app_transportes_unap_conductor/utils/theme.dart';
import 'package:flutter/material.dart';
import 'package:app_transportes_unap_conductor/services/firestore_service.dart';

class RegisterModal extends StatefulWidget {
  const RegisterModal({super.key});

  @override
  State<RegisterModal> createState() => _RegisterModalState();
}

class _RegisterModalState extends State<RegisterModal> {
  final _formKey = GlobalKey<FormState>();
  final firestoreService = FirestoreService();
  final _authViewModel = AuthViewModel();

  // Controladores
  final _apellidoPaternoController = TextEditingController();
  final _apellidoMaternoController = TextEditingController();
  final _nombresController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Datos cargados desde Firestore
  List<Map<String, dynamic>> _roles = [];
  List<Map<String, dynamic>> _carreras = [];
  String? _selectedRolId;
  String? _selectedCarreraId;
  bool _isLoading = true;
  bool _isRegistering = false;
  String? _errorMessage; // Variable para almacenar el mensaje de error

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final roles = await firestoreService.getRoles();
      final carreras = await firestoreService.getCarreras();
      final estudianteRol = roles.firstWhere(
        (rol) => (rol['nombre'] as String).toUpperCase() == "ESTUDIANTE",
        orElse: () => roles.first,
      );

      setState(() {
        _roles = roles;
        _carreras = carreras;
        _selectedRolId = estudianteRol['id'] as String;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error cargando datos: $e");
      setState(() => _isLoading = false);
    }
  }

  void _registerUser() async {
    // Limpia el mensaje de error anterior al iniciar un nuevo intento
    setState(() {
      _errorMessage = null;
    });
    
    if (_formKey.currentState!.validate() && !_isRegistering) {
      if (_passwordController.text != _confirmPasswordController.text) {
        setState(() {
          _errorMessage = 'Las contraseñas no coinciden.';
        });
        return;
      }
      const String requiredDomain = '@est.unap.edu.pe';

      if (!(_emailController.text.endsWith(requiredDomain)) ) {
        setState(() {
          _errorMessage = 'Debe ingresar un correo institucional';
        });
        return;
      }
      
      setState(() {
        _isRegistering = true;
      });

      try {
        await _authViewModel.registerUser(
          email: _emailController.text,
          password: _passwordController.text,
          nombres: _nombresController.text,
          apellidoPaterno: _apellidoPaternoController.text,
          apellidoMaterno: _apellidoMaternoController.text,
          rolId: _selectedRolId!,
          carreraId: _selectedCarreraId!,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Usuario registrado con éxito!')),
        );
        Navigator.pop(context);
      } catch (e) {
        debugPrint("Error al registrar: $e");
        setState(() {
          // Asigna el mensaje de error a la variable de estado
          _errorMessage = e.toString();
        });
      } finally {
        if (mounted) {
          setState(() {
            _isRegistering = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 12,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(0),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Crear Cuenta",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      _buildTextField(_apellidoPaternoController, "Apellido Paterno"),
                      _buildTextField(_apellidoMaternoController, "Apellido Materno"),
                      _buildTextField(_nombresController, "Nombres"),
                      _buildTextField(_emailController, "Correo electrónico", email: true),
                      
                      DropdownButtonFormField<String>(
                        value: _selectedCarreraId,
                        decoration: _inputDecoration("Carrera"),
                        items: _carreras.map((carrera) {
                          return DropdownMenuItem(
                            value: carrera['id'] as String,
                            child: Text(carrera['nombre']),
                          );
                        }).toList(),
                        onChanged: (value) => setState(() => _selectedCarreraId = value),
                        validator: (value) => value == null ? 'Selecciona una carrera' : null,
                      ),
                      const SizedBox(height: 15),

                      _buildTextField(_passwordController, "Contraseña", password: true),
                      _buildTextField(_confirmPasswordController, "Confirmar contraseña", password: true),
                      
                      // Muestra el mensaje de error aquí
                      if (_errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                        ),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                            },
                            child: const Text('Cancelar'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2A3F5F),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 40),
                            ),
                            onPressed: _isRegistering ? null : _registerUser,
                            child: _isRegistering
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text("Crear cuenta"),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label,
      {bool email = false, bool password = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: password,
        keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
        decoration: _inputDecoration(label),
        validator: (value) => value!.isEmpty ? 'Campo requerido' : null,
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    );
  }


}