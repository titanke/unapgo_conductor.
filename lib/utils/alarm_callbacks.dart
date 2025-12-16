// lib/utils/alarm_callbacks.dart

import 'dart:convert';
import 'dart:ui';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:app_transportes_unap_conductor/drivers/models/programacion_models.dart';
import 'package:app_transportes_unap_conductor/services/firestore_service.dart';
import 'package:app_transportes_unap_conductor/utils/notification_service.dart';
import 'package:flutter/material.dart'; 
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:app_transportes_unap_conductor/utils/service_manager.dart';


DateTime _getTodayTime(String time) {
    final parts = time.split(':');
    final now = DateTime.now();
    return DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
    );
}

DateTime _calculateNextRecurrentTime(DateTime currentScheduledTime, bool isRecurrent) {
    if (isRecurrent) {
        // Para rutas recurrentes semanales, programar exactamente 7 días después.
        return currentScheduledTime.add(const Duration(days: 7));
    }
    // Si no es recurrente, no devolvemos una fecha futura (la alarma muere).
    return currentScheduledTime; 
}

@pragma('vm:entry-point')
void autoStartStopCallback(int id, Map<String, dynamic>? data) async {
// Inicialización OBLIGATORIA
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  await Firebase.initializeApp();
  await NotificationService.init(); 
  
  final FirestoreService firestoreService = FirestoreService();
  final ServiceManager serviceManager = ServiceManager();
  final prefs = await SharedPreferences.getInstance();

  if (data == null) {
      print(">>> [AUTO_ALARM] Error: Datos nulos en el callback.");
      return;
  }
  
  final String action = data['action'];
  final String programacionId = data['programacionId'];
  final Map<String, dynamic> horario = data['horario'];
  final String rutaNombre = data['rutaNombre'];
  
  // ⚠️ LEER EL INDICADOR DE RECURRENCIA
  final bool isRecurrent = data['isRecurrent'] ?? false; 
  
  // El ID de alarma que se acaba de disparar
  final int currentAlarmId = id; 

  // ------------------------------------------------------------------
  // BLOQUE INICIAR
  // ------------------------------------------------------------------

  if (action == 'INICIAR') {
      if (prefs.getBool('isRutaEnProgreso') ?? false) {
          print(">>> [AUTO_INICIO] Ya hay una ruta activa. Cancelando inicio.");
          
          // Si la ruta ya está activa (por otro turno que se solapa o inicio manual), 
          // solo reprogramamos el ciclo recurrente y salimos para no interferir.
          if (isRecurrent) {
                final nextStartTime = _calculateNextRecurrentTime(_getTodayTime(horario['inicio'] as String), true);
                await AndroidAlarmManager.oneShotAt(
                  nextStartTime,
                  currentAlarmId, // Reutiliza el ID
                  autoStartStopCallback,
                  alarmClock: true,
                  wakeup: true,
                  params: data, // Pasa los mismos datos, incluyendo isRecurrent
              );
              print(">>> [INICIO CANCELADO] Reprogramado para la próxima semana: $nextStartTime (ID: $currentAlarmId)");
          }
          return;
      }
      
      print(">>> [AUTO_INICIO] Intentando iniciar ruta: $rutaNombre");
      final programacion = await firestoreService.getProgramacionById(programacionId);
      
      if (programacion != null) {
          // 1. Iniciar seguimiento en Firebase Realtime y RTDB
          await firestoreService.autoStartServiceAndTracking(programacion);

          // 2. Persistir estado local y notificar UI
          await prefs.setBool('isRutaEnProgreso', true);
          await prefs.setString('rutaActivaId', programacion.id);
          await prefs.setString('horarioActivoJson', jsonEncode(horario));
          
          // 3. 🟢 PROGRAMACIÓN DE FINALIZACIÓN para este turno
          final finString = horario['fin'] as String;
          final endDateTime = _getTodayTime(finString);
          final endAlarmId = currentAlarmId + 1; // Usamos el ID par para el FIN

          await AndroidAlarmManager.oneShotAt(
              endDateTime,
              endAlarmId,
              autoStartStopCallback,
              alarmClock: true,
              wakeup: true,
              params: {
                  'action': 'FINALIZAR',
                  'programacionId': programacionId,
                  'horario': horario,
                  'rutaNombre': rutaNombre,
                  'isRecurrent': isRecurrent, // Pasa el indicador de recurrencia
              },
          );
          print(">>> [INICIAR] Programada ALARMA DE FIN (ID: $endAlarmId) para: $endDateTime");

          // 4. 🟢 REPROGRAMACIÓN DE INICIO (Recurrencia semanal)
          if (isRecurrent) {
              final nextStartTime = _calculateNextRecurrentTime(_getTodayTime(horario['inicio'] as String), true);
              
              // Reutilizamos el ID actual (ID impar)
              await AndroidAlarmManager.oneShotAt(
                  nextStartTime,
                  currentAlarmId, 
                  autoStartStopCallback,
                  alarmClock: true,
                  wakeup: true,
                  params: data, // Pasa los mismos datos (incluyendo isRecurrent)
              );
              print(">>> [RECURRENCIA] Alarma ID $currentAlarmId reprogramada para $nextStartTime");
          }

          // 5. Notificación al conductor
          await NotificationService.showSimpleNotification(
              id: 100 + programacionId.hashCode,
              title: "Ruta Iniciada Automáticamente 🚍", 
              body: "La ruta $rutaNombre ha comenzado (${horario['inicio']})."
          );
      }
  }

  else if (action == 'FINALIZAR') {
    // Finalizar solo si es la ruta programada
    if (prefs.getString('rutaActivaId') == programacionId) {
      print(">>> [AUTO_FIN] Finalizando ruta: $rutaNombre");

      final programacion = await firestoreService.getProgramacionById(programacionId);
      
      if (programacion != null) {
        await firestoreService.actualizarRegistroHistorial();
        await firestoreService.finalizarSeguimientoDeRuta(programacion.vehiculoId.id, programacion.rutaId);
        
        // Limpiar estado persistido
        await prefs.remove('isRutaEnProgreso');
        await prefs.remove('rutaActivaId');
        await prefs.remove('horarioActivoJson');
        
        // Detener el Foreground Service (si ya no hay otra ruta programada)
        await serviceManager.sendEvent("stop_service", {});

        // Notificación al conductor
        await NotificationService.showSimpleNotification(
          id: 200 + programacionId.hashCode,
          title: "Ruta Finalizada Automáticamente 🛑", 
          body: "La ruta $rutaNombre ha terminado (${horario['fin']})."
        );
      }
    }
  }
}