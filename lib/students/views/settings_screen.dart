// En students/views/settings_screen.dart

import 'package:app_transportes_unap_conductor/students/viewmodels/settings_view_model.dart';
import 'package:app_transportes_unap_conductor/utils/theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';


class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsViewModel>(
      builder: (context, settingsViewModel, child) {
        
        final user = settingsViewModel.user;
        final hasNotifyingStops = settingsViewModel.hasNotifyingStops;
        
        final bool systemAlertsEnabled = user?.notificacionPersonalizada ?? false;
        final bool showFavoritesFirst = user?.mostrarFavoritosPrimero ?? false;

        return Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.notifications_active, color: AppTheme.primaryColor),
                            SizedBox(width: 8),
                            Text('Notificaciones', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                          ],
                        ),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Paraderos'),
                          subtitle: const Text('Recibe notificaciones sobre el bus más cercano a los paraderos seleccionados'),
                          trailing: Switch(
                            value: hasNotifyingStops,
                            onChanged: (newValue) async {
                              // Tu lógica de confirmación aquí
                              if (!newValue) {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Confirmar'),
                                    content: const Text('¿Estás seguro de que quieres desactivar las notificaciones de paraderos? Esto eliminará todas las notificaciones activas.'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
                                      TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Confirmar')),
                                    ],
                                  ),
                                );
                                if (confirmed == true) {
                                  await settingsViewModel.clearAllStopNotifications();
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notificaciones de paraderos desactivadas y limpiadas.')));
                                }
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Activa las notificaciones de los paraderos desde la pantalla de Rutas.')));
                              }
                            },
                          ),
                        ),
                        // Fila para Alertas del sistema
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Alertas del sistema'),
                          subtitle: const Text('Notificaciones sobre interrupciones del servicio, anuncios y otros'),
                          trailing: Switch(
                            value: systemAlertsEnabled,
                            onChanged: (newValue) async {
                              await settingsViewModel.updateSystemAlertsPreference(newValue);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Notificaciones de alertas del sistema: ${newValue ? 'activadas' : 'desactivadas'}')),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Sección de Preferencias
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.settings, color: AppTheme.primaryColor),
                            SizedBox(width: 8),
                            Text('Preferencias', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                          ],
                        ),
                        const Divider(),
                        // Fila para Mostrar favoritos primero
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Mostrar favoritos primero'),
                          subtitle: const Text('Priorizar rutas marcadas como favoritas'),
                          trailing: Switch(
                            value: showFavoritesFirst,
                            onChanged: (newValue) async {
                              await settingsViewModel.updateShowFavoritesPreference(newValue);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Mostrar favoritos primero: ${newValue ? 'activado' : 'desactivado'}')),
                              );
                            },
                          ),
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
}