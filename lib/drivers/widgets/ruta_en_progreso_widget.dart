import 'package:app_transportes_unap_conductor/drivers/models/programacion_models.dart';
import 'package:flutter/material.dart';

class RutaEnProgresoContainer extends StatefulWidget {
  final ProgramacionModel programacion;
  final Map<String, dynamic> horarioActivo;
  final Future<void> Function() onFinalizar;

  const RutaEnProgresoContainer({
    super.key, // Añadir key
    required this.programacion,
    required this.horarioActivo,
    required this.onFinalizar,
  });

  @override
  State<RutaEnProgresoContainer> createState() => _RutaEnProgresoContainerState();
}

class _RutaEnProgresoContainerState extends State<RutaEnProgresoContainer> {
  bool _isLoading = false;

void _handleFinalizarRuta() async { 
    if (_isLoading) return; 

    setState(() {
      _isLoading = true;
    });

    try {

      await widget.onFinalizar(); 
      

      
    } catch (e) {
      if (mounted) {
         setState(() {
           _isLoading = false;
         });
      }
      print('Error al finalizar ruta: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(top: 0, bottom: 15),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ruta en Progreso', style: TextStyle(fontWeight: FontWeight.bold)),
            Text(
              'La ruta está actualmente en ejecución: Horario actual ${widget.horarioActivo['inicio']} - ${widget.horarioActivo['fin']}',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildDetailBox('Duración estimada', '${widget.programacion.tiempoRuta}'),
                _buildDetailBox('Vueltas totales', '${widget.programacion.vueltas}'),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleFinalizarRuta, 
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: _isLoading // 💡 NUEVO: Muestra un indicador de carga
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3,
                        ),
                      )
                    : const Text('Finalizar ruta'),
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildDetailBox(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}