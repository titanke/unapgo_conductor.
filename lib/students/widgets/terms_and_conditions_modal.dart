// lib/students/widgets/terms_and_conditions_modal.dart

import 'package:app_transportes_unap_conductor/utils/theme.dart';
import 'package:flutter/material.dart';

class TermsAndConditionsModal extends StatefulWidget {
  final VoidCallback onAccepted;

  const TermsAndConditionsModal({super.key, required this.onAccepted});

  @override
  _TermsAndConditionsModalState createState() => _TermsAndConditionsModalState();
}

class _TermsAndConditionsModalState extends State<TermsAndConditionsModal> {
  bool _hasAccepted = false;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.4,
        padding: const EdgeInsets.all(16.0),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Términos y condiciones',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),

              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1. Uso de datos para proyecto de investigación de tesis',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Al acceder y utilizar este servicio, usted acepta estar sujeto a estos términos y condiciones de uso. Si no está de acuerdo con alguna parte de estos términos, no debe utilizar nuestro servicio.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    // Aquí puedes añadir más texto de términos y condiciones si lo necesitas
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Checkbox(
                  value: _hasAccepted,
                  onChanged: (bool? newValue) {
                    setState(() {
                      _hasAccepted = newValue ?? false;
                    });
                  },
                ),
                const Text('He leído y acepto los términos y condiciones'),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: _hasAccepted ? () {
                    Navigator.of(context).pop();
                    widget.onAccepted();
                  } : null,
                  child: const Text('Aceptar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}