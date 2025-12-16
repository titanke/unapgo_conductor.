import 'package:app_transportes_unap_conductor/auth/models/user_models.dart';
import 'package:app_transportes_unap_conductor/students/viewmodels/account_view_model.dart';
import 'package:app_transportes_unap_conductor/utils/theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class EditProfileModal extends StatefulWidget {
  final UserModel user;

  const EditProfileModal({Key? key, required this.user}) : super(key: key);

  @override
  State<EditProfileModal> createState() => _EditProfileModalState();
}

class _EditProfileModalState extends State<EditProfileModal> {

  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nombresController;
  late TextEditingController _apellidoPaternoController;
  late TextEditingController _apellidoMaternoController;

  @override
  void initState() {
    super.initState();
    _loadInitialData();

    _apellidoPaternoController = TextEditingController(text: widget.user.apellidoPaterno);
    _apellidoMaternoController = TextEditingController(text: widget.user.apellidoMaterno);
    _nombresController = TextEditingController(text: widget.user.nombres);

  }

  Future<void> _loadInitialData() async {
    setState(() {});
  }


  // Este método es la clave. Se llama cuando el widget padre se reconstruye
  // con nuevos datos. Aquí actualizamos los controladores si los datos han cambiado.
  @override
  void didUpdateWidget(covariant EditProfileModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Verificamos si los datos del usuario han cambiado para evitar
    // reconstrucciones innecesarias.
    if (widget.user.nombres != oldWidget.user.nombres) {
      _nombresController.text = widget.user.nombres;
    }
    if (widget.user.apellidoPaterno != oldWidget.user.apellidoPaterno) {
      _apellidoPaternoController.text = widget.user.apellidoPaterno;
    }

    if (widget.user.apellidoMaterno != oldWidget.user.apellidoMaterno) {
      _apellidoMaternoController.text = widget.user.apellidoMaterno;
    }
  }

  @override
  void dispose() {
    _nombresController.dispose();
    _apellidoPaternoController.dispose();
    _apellidoMaternoController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,// para que se suba el modal al escribir en el teclado
          left: 16.0,
          right: 16.0,
          top: 12.0,
        ),

      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Editar Perfil',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _apellidoPaternoController,
              decoration: const InputDecoration(
                labelText: 'Apellido Paterno',
                border: OutlineInputBorder(),
              ),
                validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Campor requerido';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _apellidoMaternoController,
              decoration: const InputDecoration(
                labelText: 'Apellido Materno',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Campor requerido';
                }
                return null;
              },              
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nombresController,
              decoration: const InputDecoration(
                labelText: 'Nombres',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Campor requerido';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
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
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      final viewModel =
                          Provider.of<AccountViewModel>(context, listen: false);

                      await viewModel.updateProfile(
                        apellidoPaterno: _apellidoPaternoController.text.trim(),
                        apellidoMaterno: _apellidoMaternoController.text.trim(),
                        nombres: _nombresController.text.trim(),
                      );

                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Perfil actualizado correctamente.'),
                        ),
                      );
                    }
                  },
                  child: const Text('Guardar'),
                ),

              ],
            ),
            const SizedBox(height: 10),
          ],
        ),
        ),
      ),
    );
  }
}
