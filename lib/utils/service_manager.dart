// service_manager.dart

import 'dart:async';
import 'package:app_transportes_unap_conductor/main.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class ServiceManager {
  static final ServiceManager _instance = ServiceManager._internal();
  factory ServiceManager() => _instance;
  ServiceManager._internal();
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  final FlutterBackgroundService _service = FlutterBackgroundService();



  Completer<void>? _serviceReadyCompleter;

  Future<void> _configureAndStartService() async {
    print(">>> [ServiceManager] - Configuracion y arranque del servicio...");
    
    // Este listener debe configurarse antes de llamar a `startService`.
    _serviceReadyCompleter = Completer<void>();
    _service.on('ready').listen((event) {
      if (_serviceReadyCompleter != null && !_serviceReadyCompleter!.isCompleted) {
        _serviceReadyCompleter?.complete();
        print(">>> [ServiceManager] - Completer se ha completado. Servicio listo.");
      }
    });


  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'my_foreground', // id del canal de notificaciones
    'MY FOREGROUND SERVICE', // titulo del canal
    description: 'Este canal se utiliza para notificaciones del servicio en segundo plano.',
    importance: Importance.low,
  );

    // Instancia de Flutter Local Notifications
    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    await _service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true, //para que sea persistente al cerrarlo
        notificationChannelId: 'my_foreground',
        initialNotificationTitle: 'UNAP GO - Conductor',
        initialNotificationContent: 'Enviando ubicación al sistema',
        foregroundServiceNotificationId: 888,
        
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );

    await _service.startService();
    print(">>> [ServiceManager] - Servicio iniciado correctamente. Esperando que esté listo...");
    // Espera a que el servicio envíe el evento 'ready'.
    await _serviceReadyCompleter!.future;
  }

  Future<bool> isServiceRunning() async {
    return await _service.isRunning();
  }


  Future<void> sendEvent(String action, Map<String, dynamic> data) async {
    if (!await _service.isRunning()) {
      await _configureAndStartService();
    } else {
      print(">>> [ServiceManager] - El servicio ya esta corriendo. Enviando evento...");
    }

    if (action == 'iniciar_actualizacion') {
      //await NotificationService.showTrackingNotification();
    }

    _service.invoke(action, data);
    print(">>> [ServiceManager] - Evento '$action' enviado.");
  }



}