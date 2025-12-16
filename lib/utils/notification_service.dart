import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  /// Inicializa las notificaciones
  static Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher'); 

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _notifications.initialize(initializationSettings);
  }

  /// Muestra la notificación persistente (foreground service style)
  static Future<void> showTrackingNotification() async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'tracking_channel', // id del canal
      'Tracking', // nombre del canal
      channelDescription: 'Notificación persistente del seguimiento del bus',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true, // 👈 la hace persistente
      autoCancel: false,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _notifications.show(
      0, // id de la notificación
      'UNAPGO - Conductor',
      'Seguimiento en curso del bus',
      platformChannelSpecifics,
    );
  }

static Future<void> showSimpleNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'simple_alert_channel', // Nuevo ID de canal para notificaciones no persistentes
      'Alertas de Horario', // Nombre del canal
      channelDescription: 'Canal para alertas de inicio y fin de ruta.',
      importance: Importance.high, // Importancia alta para alertas de tiempo
      priority: Priority.high,
      ongoing: false, // NO persistente
      autoCancel: true, // Se cierra al tocar
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _notifications.show(
      id, // Utiliza el ID proporcionado para que cada alarma tenga su propia notificación
      title,
      body,
      platformChannelSpecifics,
    );
  }


  /// Cancela la notificación (cuando finaliza el seguimiento)
  static Future<void> cancelTrackingNotification() async {
    await _notifications.cancel(0); // 👈 cancela por id
  }
}
