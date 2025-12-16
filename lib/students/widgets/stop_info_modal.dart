// lib/widgets/stop_info_modal.dart

import 'package:app_transportes_unap_conductor/students/models/route_models.dart';
import 'package:app_transportes_unap_conductor/students/models/stop_models.dart';
import 'package:app_transportes_unap_conductor/students/viewmodels/map_view_model.dart';
import 'package:app_transportes_unap_conductor/utils/theme.dart' show AppTheme;
import 'package:flutter/material.dart';

import 'package:app_transportes_unap_conductor/services/firestore_service.dart';

class StopInfoModal extends StatefulWidget {
  final StopModel stop;

  const StopInfoModal({
    super.key,
    required this.stop,
  });

  @override
  State<StopInfoModal> createState() => _StopInfoModalState();
}

class _StopInfoModalState extends State<StopInfoModal> {
  final _firestoreService = FirestoreService();
  final MapViewModel _mapViewModel = MapViewModel();
  late Future<List<Map<String, dynamic>>> _routesInfoFuture;
  late String _currentUserId;
  bool _isNotifying = false; 

  @override
  void initState() {
    super.initState();
    _currentUserId = _firestoreService.currentUserId; 
    _routesInfoFuture = _mapViewModel.getRoutesInfoForStop(widget.stop.id);

    _checkNotificationStatus(); // Verifica el estado inicial de notificación
  }

  // Verifica si el usuario ya está notificando este paradero
  Future<void> _checkNotificationStatus() async {
    final status = await _mapViewModel.isNotifyingStop(_currentUserId, widget.stop.id);
    setState(() {
      _isNotifying = status;
    });
  }

  // Alterna el estado de notificación y actualiza la UI
  void _toggleNotification() async {
    setState(() {
      _isNotifying = !_isNotifying; // Optimistic UI update
    });
    try {
      await _mapViewModel.toggleStopNotification(_currentUserId, widget.stop.id, !_isNotifying);
    } catch (e) {
      // Si falla, revertir el estado de la UI
      setState(() {
        _isNotifying = !_isNotifying;
      });
      print("Error al alternar notificación: $e");
    }
  }

  // Función para acortar el nombre de la ruta
  String _shortenRouteName(String name) {
    final parts = name.split(' ');
    if (parts.length >= 3) {
      final origin = parts[0][0];
      final destination = parts.last[0];
      return '$origin->$destination';
    }
    return name;
  }

  // Widget para mostrar un solo item de ruta
  Widget _buildRouteItem(Map<String, dynamic> routeInfo) {
    final route = routeInfo['route'] as RouteModel;
    final tipoParadero = routeInfo['tipo_paradero'] as String;
    final int hexColor = int.parse('0xFF${route.color.substring(1)}');
    Color getStatusColor(String tipo) {
      if ((tipo.toUpperCase()).contains('INICIAL')) return Colors.green.shade100;
      if ((tipo.toUpperCase()).contains('FINAL')) return Colors.red.shade100;
      return Colors.orange.shade100;
    }

    Color getStatusTextColor(String tipo) {
      if ((tipo.toUpperCase()).contains('INICIAL')) return Colors.green.shade800;
      if ((tipo.toUpperCase()).contains('FINAL')) return Colors.red.shade800;
      return Colors.orange.shade800;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0.0, vertical: 4.0), 
      child: Card(
        elevation: 1,
        margin: EdgeInsets.zero, 
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Color(hexColor),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _shortenRouteName(route.nombre),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: getStatusColor(tipoParadero),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _shortenRouteName(tipoParadero),
                  style: TextStyle(
                    fontSize: 12,
                    color: getStatusTextColor(tipoParadero),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.2,
      maxChildSize: 0.9,
      expand: false,
      builder: (BuildContext context, ScrollController scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(context).viewInsets.bottom,
                      left: 16.0,
                      right: 16.0,
                      top: 12.0,
                    ),                 
                  child: 
                  Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Información del Paradero",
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
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0), 
                child: Card(
                  elevation: 2,
                  margin: EdgeInsets.zero, 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.orange.shade400,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.location_on, color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.stop.nombre,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                              ),
                              Text(
                                widget.stop.direccion,
                                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: _toggleNotification,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _isNotifying ? Colors.orange : Colors.grey.shade200, // Color dinámico
                              shape: BoxShape.circle,
                              border: _isNotifying ? null : Border.all(color: Colors.grey.shade400, width: 1.5), // Borde si no está notificando
                            ),
                            child: Center(
                              child: Icon(
                                _isNotifying ? Icons.notifications : Icons.notifications_none, // Icono dinámico
                                color: _isNotifying ? Colors.white : Colors.orange, // Color del icono
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0), 
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Rutas que pasan por este paradero",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),                   
                    ),
                ),
              ),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _routesInfoFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text("Error al cargar rutas: ${snapshot.error}"));
                    }
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(child: Text("No hay rutas asociadas a este paradero."));
                    }

                    final routesInfo = snapshot.data!;
                    return ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0), // Padding ajustado
                      itemCount: routesInfo.length,
                      itemBuilder: (context, index) {
                        return _buildRouteItem(routesInfo[index]);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}