import 'package:app_transportes_unap_conductor/auth/models/user_models.dart';
import 'package:app_transportes_unap_conductor/students/viewmodels/account_view_model.dart';
import 'package:app_transportes_unap_conductor/students/widgets/edit_profile_modal.dart';
import 'package:app_transportes_unap_conductor/students/widgets/change_password_modal.dart';
import 'package:app_transportes_unap_conductor/students/widgets/delete_account_modal.dart';
import 'package:app_transportes_unap_conductor/utils/theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';


class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

void _showEditProfileModal(BuildContext context, UserModel user) {
  showModalBottomSheet(
    context: context, 
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
    ),
    builder: (_) => EditProfileModal(user: user),

  );
}

void _showLogoutConfirmationModal(BuildContext context, AccountViewModel viewModel) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
        actions: <Widget>[
          TextButton(
            child: const Text('Cancelar'),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2A3F5F),
            ),
            child: const Text('Sí, cerrar sesión', style: TextStyle(color: Colors.white)),
            onPressed: () {
              viewModel.signOut();
              Navigator.of(context).pop();
            },
          ),
        ],
      );
    },
  );
}
  @override
  Widget build(BuildContext context) {
    return Consumer<AccountViewModel>(
      builder: (context, viewModel, child) {
        if (viewModel.isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (viewModel.errorMessage != null) {
          return Center(
            child: Text(viewModel.errorMessage!),
          );
        }

        final user = viewModel.user;
        if (user == null) {
          return const Center(
            child: Text('No se encontraron datos de usuario.'),
          );
        }

        return Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Sección de información de perfil
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 32,
                          backgroundColor: Color(0xFF2A3F5F),
                          child: Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${user.nombres} ${user.apellidoPaterno} ${user.apellidoMaterno}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Miembro desde ${user.fechaCreacion.day}/${user.fechaCreacion.month}/${user.fechaCreacion.year}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.circle, color: Colors.green, size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    viewModel.estadoName ?? 'Cargando...',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit, color: Color(0xFF2A3F5F)),
                          onPressed: () => _showEditProfileModal(context, user),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, // <-- Agrega esta línea
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.person, // Primer icono, representando a una persona
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8), // Espacio entre el segundo icono y el texto
                            const Text(
                              'Información Personal',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const Divider(),
                        _buildInfoRow('Correo electrónico', user.email),
                        _buildInfoRow('Carrera', viewModel.carreraName ?? 'Cargando...'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Título con el icono
                        Row(
                          children: [
                            const Icon(Icons.settings, color: AppTheme.primaryColor, size: 20),
                            const SizedBox(width: 8),
                            const Text(
                              'Acciones de Cuenta',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const Divider(),

                        // Botones usando el widget _buildActionTile modificado
                        _buildActionTile(
                          context,
                          'Cambiar contraseña',
                          Icons.lock_outline, // Icono para cambiar contraseña
                          () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
                              ),
                              builder: (_) => const ChangePasswordModal(),
                            );
                          },
                        ),
                        _buildActionTile(
                          context,
                          'Eliminar cuenta',
                          Icons.delete_outline, // Icono para eliminar cuenta
                          () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
                              ),
                              builder: (_) => const DeleteAccountModal(),
                            );
                          },
                          textColor: Colors.red,
                        ),

                        const Divider(height: 1),

                        // Botón de cerrar sesión con un modal de confirmación
                        _buildActionTile(
                          context,
                          'Cerrar sesión',
                          Icons.logout, // Icono para cerrar sesión
                          () {
                            _showLogoutConfirmationModal(context, viewModel);
                          },
                          textColor: const Color(0xFF2A3F5F),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

Widget _buildInfoRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8.0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        Flexible( // Envolviendo el Text en Flexible
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
            ),
            overflow: TextOverflow.ellipsis, // Opcional: para mostrar '...'
            textAlign: TextAlign.right, // Opcional: para alinear el texto a la derecha
          ),
        ),
      ],
    ),
  );
}

Widget _buildActionTile(
    BuildContext context,
    String title,
    IconData icon, 
    VoidCallback onTap, {
    Color textColor = Colors.black,
  }) {
    return ListTile(
      leading: Icon(icon, color: textColor), 
      title: Text(
        title,
        style: TextStyle(color: textColor, fontWeight: FontWeight.w500),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey), 
      onTap: onTap,
    );
  }
}
