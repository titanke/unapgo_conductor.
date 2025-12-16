import 'package:app_transportes_unap_conductor/students/models/route_models.dart';
import 'package:app_transportes_unap_conductor/utils/theme.dart';
import 'package:flutter/material.dart';


class RouteSelectorWidget extends StatefulWidget {
  final List<RouteModel> allRoutes;
  final List<RouteModel> selectedRoutes;
  final ValueChanged<List<RouteModel>> onRoutesChanged;
  final Map<String, int> paraderoCounts;

  const RouteSelectorWidget({
    super.key,
    required this.allRoutes,
    required this.selectedRoutes,
    required this.onRoutesChanged,
    required this.paraderoCounts,
  });

  @override
  _RouteSelectorWidgetState createState() => _RouteSelectorWidgetState();
}

class _RouteSelectorWidgetState extends State<RouteSelectorWidget> {
  final TextEditingController _searchController = TextEditingController();

  List<RouteModel> _filteredRoutes = [];
  bool _isExpanded = false;
  @override
  void initState() {
    super.initState();
    _filteredRoutes = widget.allRoutes;
    _searchController.addListener(_filterRoutes);
  }

  @override
  void didUpdateWidget(covariant RouteSelectorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.allRoutes != oldWidget.allRoutes) {
      _filterRoutes();
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterRoutes);
    _searchController.dispose();
    super.dispose();
  }

  void _filterRoutes() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredRoutes = widget.allRoutes.where((route) {
        return route.nombre.toLowerCase().contains(query);
      }).toList();
    });
  }

  void _toggleRouteSelection(RouteModel route) {
    List<RouteModel> newSelectedRoutes = List.from(widget.selectedRoutes);
    if (newSelectedRoutes.contains(route)) {
      newSelectedRoutes.remove(route);
    } else {
      newSelectedRoutes.add(route);
    }
    widget.onRoutesChanged(newSelectedRoutes);
  }

  String _shortenRouteName(String name) {
    final parts = name.split(' ');
    if (parts.length >= 3) {
      final origin = parts[0][0];
      final destination = parts.last[0];
      return '$origin->${destination}';
    }
    return name;
  }

  @override
  Widget build(BuildContext context) {
    bool hasSelectedRoutes = widget.selectedRoutes.isNotEmpty;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    child: hasSelectedRoutes
                        ? SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Wrap(
                              spacing: 6.0,
                              runSpacing: 4.0,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 200),
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 12, 
                                    fontWeight: FontWeight.bold,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      "Rutas Seleccionadas (${widget.selectedRoutes.length})",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.primaryColor,
                                      ),
                                    ),
                                  ),
                                ),
                                ...widget.selectedRoutes.toList().map((route) {
                                  final int hexColor = int.parse('0xFF${route.color.substring(1)}');
                                  return Chip(
                                    avatar: CircleAvatar(
                                      backgroundColor: Color(hexColor),
                                      radius: 4,
                                    ),
                                    label: Text(
                                      _shortenRouteName(route.nombre),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    onDeleted: () => _toggleRouteSelection(route),
                                    deleteIcon: const Icon(Icons.close, size: 16),
                                    visualDensity: VisualDensity.compact,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  );
                                }).toList(),
                              ],
                            ),
                          )
                        : const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "Rutas Seleccionadas",
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                  ),
                ),
                IconButton(
                  icon: Icon(_isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
                  onPressed: () {
                    setState(() {
                      _isExpanded = !_isExpanded;
                    });
                  },
                ),
              ],
            ),
          ),
          // Contenido expandible
          if (_isExpanded)
              Column(
                children: [
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: "Buscar rutas",
                        prefixIcon: const Icon(Icons.search),
                        // El borde se quita al usar OutlineInputBorder con borderSide.none
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true, 
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 10),
                      ),
                    ),
                  ),
                  // Eliminamos el padding vertical para que no haya espacio extra
                  // Añadimos el padding del ListView para que los bordes se vean bien
                  ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 0.0), // Padding vertical a 0
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _filteredRoutes.length,
                    itemBuilder: (context, index) {
                      final route = _filteredRoutes[index];
                      final isSelected = widget.selectedRoutes.contains(route);
                      final int hexColor = int.parse('0xFF${route.color.substring(1)}');
                      final paraderoCount = widget.paraderoCounts[route.id] ?? 0;
                      return ListTile(
                        onTap: () => _toggleRouteSelection(route),
                        leading: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: Color(hexColor),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        title: Text(route.nombre),
                        subtitle: Text("Total paraderos: $paraderoCount"),
                        trailing: Switch(
                          value: isSelected,
                          onChanged: (_) => _toggleRouteSelection(route),
                          // La bolita es siempre blanca
                          thumbColor: MaterialStateProperty.all(Colors.white),
                          // El fondo del switch
                          activeTrackColor: Color(hexColor),
                          inactiveTrackColor: const Color.fromARGB(52, 88, 86, 86),
                        ),
                      );
                    },
                  ),
                ],
              ),
        ],
      ),
    );
  }
}