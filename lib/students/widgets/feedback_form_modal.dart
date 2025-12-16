import 'package:app_transportes_unap_conductor/students/models/feedback_models.dart';
import 'package:app_transportes_unap_conductor/utils/theme.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart'; // Importa este para `FilteringTextInputFormatter`
// Asume que FeedbackModel está en su propio archivo

class FeedbackFormModal extends StatefulWidget {
  const FeedbackFormModal({Key? key}) : super(key: key);

  @override
  _FeedbackFormModalState createState() => _FeedbackFormModalState();
}

class _FeedbackFormModalState extends State<FeedbackFormModal> {
  int _currentStep = 1;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _sugerenciaController = TextEditingController();
  final TextEditingController _tiempoEsperaController = TextEditingController();

  // Función para enviar los datos a Firestore usando el modelo
  Future<void> _submitFeedback() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Convertir el texto a int
    final int? tiempoEspera = int.tryParse(_tiempoEsperaController.text);
    if (tiempoEspera == null) return; // No enviar si no es un número

    final feedback = FeedbackModel(
      id: '',
      tiempoEspera: tiempoEspera,
      sugerencias: _sugerenciaController.text,
      fechaEnvio: DateTime.now(), // Firestore usará serverTimestamp()
      usuarioId: user.uid,
    );

    await FirebaseFirestore.instance.collection('feedback').add(feedback.toFirestore());
    
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gracias por tu feedback.')),
      );
    }
  }

  void _changeStep(int step) {
    if (_currentStep != step) {
      // Oculta el teclado antes de cambiar de paso
      FocusScope.of(context).unfocus();
      setState(() {
        _currentStep = step;
      });
    }
  }

  @override
  void dispose() {
    _sugerenciaController.dispose();
    _tiempoEsperaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: EdgeInsets.only(
          bottom: 10,
          left: 16.0,
          right: 16.0,
          top: 12.0,
        ),        
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Sugerencias",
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
                _buildStepIndicator(),
                if (_currentStep == 1)
                  _buildTiempoEsperaStep(),
                if (_currentStep == 2)
                  _buildSugerenciasStep(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTiempoEsperaStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          "Tiempo de espera",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),         
          ),
        const SizedBox(height: 8),
        const Text("¿Cuánto tiempo te toma normalmente conseguir un bus? (minutos)",
          style: TextStyle(
            fontSize: 14,
          ), 
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _tiempoEsperaController,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly // Solo acepta dígitos
          ],
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: "Ej. 15",
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Por favor ingresa un número';
            }
            return null;
          },
        ),
        const SizedBox(height: 24),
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
                  _changeStep(2);
                }
              },
              child: const Text('Continuar'),
            )

          ],
        ),
      ],
    );
  }
  final _sugerenciaFormKey = GlobalKey<FormState>();

  Widget _buildSugerenciasStep() {
    return Form(
      key: _sugerenciaFormKey, 
      child: 
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            "Mejoras",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),          
          ),
          const SizedBox(height: 8),
          const Text("Comparte tus ideas para mejorar el aplicativo",
            style: TextStyle(
              fontSize: 14,
            ), 
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _sugerenciaController,
            maxLines: 5,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Por favor ingresa tus sugerencias';
              }
              return null;
            },
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: "Escribe tu sugerencia aquí...",
            ),
          ),
          const SizedBox(height: 24),
  
            Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => _changeStep(1),
                    child: const Text('Atrás'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      if (_sugerenciaFormKey.currentState!.validate()) {
                        _submitFeedback();
                      }
                    },
                    child: const Text('Continuar'),
                  )

                ],
              ),
        ],
      )
  
    );

  }

  Widget _buildStepIndicator() {
    return Padding(
      padding: const EdgeInsets.only(top: 0, bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _changeStep(1),
            child: _buildStepCircle(1, _currentStep == 1),
          ),
          _buildStepLine(),
          GestureDetector(
            onTap: () => _changeStep(2),
            child: _buildStepCircle(2, _currentStep == 2),
          ),
        ],
      ),
    );
  }

  Widget _buildStepCircle(int stepNumber, bool isActive) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: isActive ? Colors.green : Colors.grey[300],
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          '$stepNumber',
          style: TextStyle(
            color: isActive ? Colors.white : Colors.black,
            fontSize: 12, // Tamaño de fuente más pequeño
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildStepLine() {
    return Container(
      width: 25,
      height: 2,
      color: Colors.grey[400],
    );
  }
}