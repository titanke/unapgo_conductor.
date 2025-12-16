import 'dart:convert';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:app_transportes_unap_conductor/drivers/models/programacion_models.dart';
import 'package:app_transportes_unap_conductor/drivers/widgets/card_programacion.dart';
import 'package:app_transportes_unap_conductor/drivers/widgets/ruta_en_progreso_widget.dart';
import 'package:app_transportes_unap_conductor/main.dart';
import 'package:app_transportes_unap_conductor/students/models/route_models.dart';
import 'package:app_transportes_unap_conductor/utils/theme.dart';
import 'package:flutter/material.dart';
import 'package:app_transportes_unap_conductor/services/firestore_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart'; 
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_transportes_unap_conductor/utils/service_manager.dart';
import 'package:app_transportes_unap_conductor/utils/alarm_callbacks.dart';

class PanelConductorScreen extends StatefulWidget {
  @override
  _PanelConductorScreenState createState() => _PanelConductorScreenState();
}

class _PanelConductorScreenState extends State<PanelConductorScreen> { 
  final FirestoreService _firestoreService = FirestoreService();
  bool _isRutaEnProgreso = false;
  ProgramacionModel? _rutaActiva;
  Map<String, dynamic>? _horarioActivo;
  String? _autoScheduledProgramId; 
    
    final String _autoScheduledKey = 'autoScheduledProgramId';
@override
void initState() {
  super.initState();
    _loadAutoScheduleState(); // Carga el estado al iniciar
  _verificarEstadoDeRutaAlIniciar();
}

final ServiceManager _serviceManager = ServiceManager();


Future<void> _loadAutoScheduleState() async {
    final prefs = await SharedPreferences.getInstance();
    final scheduledId = prefs.getString(_autoScheduledKey);
    
    // Solo actualizamos si el ID cargado es diferente al actual
    if (scheduledId != _autoScheduledProgramId) {
        setState(() {
            _autoScheduledProgramId = scheduledId;
        });
    }
}

Future<void> _verificarEstadoDeRutaAlIniciar() async {
  final prefs = await SharedPreferences.getInstance();

  final bool enProgreso = prefs.getBool('isRutaEnProgreso') ?? false;

  if (enProgreso && !(await _serviceManager.isServiceRunning())) {

    print(">>> [SYNC-CHECK] Desincronización detectada. Limpiando estado persistido.");
    await prefs.remove('isRutaEnProgreso');
    await prefs.remove('rutaActivaId');
    await prefs.remove('horarioActivoJson');
    return; // No hay nada más que hacer
  }

  if (enProgreso) {
    print(">>> [STATE-RESTORE] Se detectó una ruta activa. Restaurando estado de la UI...");
    final rutaId = prefs.getString('rutaActivaId');
    final horarioJson = prefs.getString('horarioActivoJson');

    if (rutaId != null && horarioJson != null) {
      final programacion = await _firestoreService.getProgramacionById(rutaId);
      final horario = jsonDecode(horarioJson) as Map<String, dynamic>;

      if (programacion != null) {
        setState(() {
          _isRutaEnProgreso = true;
          _rutaActiva = programacion;
          _horarioActivo = horario;
        });
      }
    }
  }
}



Future<bool> checkAndRequestNotificationPermission(BuildContext context) async {
  final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  // iOS
  final IOSFlutterLocalNotificationsPlugin? iosImplementation =
      flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

  if (iosImplementation != null) {
    final bool? result = await iosImplementation.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    if (result == false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Los permisos de notificación fueron denegados en iOS.'),
        ),
      );
      return false;
    }
    return true;
  }

  final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
      flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  if (androidImplementation != null) {
    final bool? granted =
        await androidImplementation.requestNotificationsPermission();
    if (granted == null || !granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Los permisos de notificación fueron denegados en Android.'),
        ),
      );
      return false;
    }
    return true;
  }

  return false;
}

Future<bool> requestIgnoreBatteryOptimization(BuildContext context) async {
  var status = await Permission.ignoreBatteryOptimizations.status;

  if (status.isGranted) {
    return true;
  }

  if (status.isDenied) {

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Por favor, active "Sin restricciones" en bateria para que la aplicación funcione en segundo plano.')),
    );

    await Geolocator.openAppSettings();
    
    return false;
  }
  
  return false;
}



//logica ruta autoprogramacion


Future<void> autoCancelSchedule(ProgramacionModel prog) async {
  
  int alarmIdBase = prog.id.hashCode; 
  for (int i = 0; i < 100; i++) {
  await AndroidAlarmManager.cancel(alarmIdBase + i); 
  }
  print(">>> [SCHEDULER] Canceladas alarmas automáticas para la ruta ${prog.rutaId.id}.");
  
  final prefs = await SharedPreferences.getInstance();
  final bool prefsRemoved = await prefs.remove(_autoScheduledKey); // 👈 Asegurarse del await

  if (_isRutaEnProgreso && _rutaActiva?.id == prog.id) {
          print(">>> [CANCEL] Deteniendo la ruta activa ${_rutaActiva!.id} por cancelación de programación.");
          
          await finalizarRuta(); 
      } else {
          setState(() {
              _autoScheduledProgramId = null;
          });
      }
    
  ScaffoldMessenger.of(context).showSnackBar(
  const SnackBar(content: Text("Programación automática cancelada.")),
  );
}

bool isRouteCurrentlyAutoScheduled(String programacionId, String autoScheduledId) {
    return autoScheduledId == programacionId;
}

  DateTime _getNextAlarmTime(String time) {
    final parts = time.split(':');
    final now = DateTime.now();
    
    int hour = int.parse(parts[0]);
    int minute = int.parse(parts[1]);
    
    DateTime scheduledTime = DateTime(now.year, now.month, now.day, hour, minute);

    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }
    return scheduledTime;
  }

  //Autoprogramar para otros dias

  final Map<String, int> _dayMapping = {
    'Dom': 7, 
    'Lun': 1, 
    'Mar': 2,
    'Mié': 3, // Usar tilde (o sin tilde, si así lo guardas en Firestore)
    'Jue': 4,
    'Vie': 5,
    'Sáb': 6,
  };

  DateTime? _getNextSingleOccurrence(ProgramacionModel prog, Map<String, dynamic> horario) {
  final now = DateTime.now();
  final inicioString = horario['inicio'] as String;
  final parts = inicioString.split(':');
  int hour = int.parse(parts[0]);
  int minute = int.parse(parts[1]);

  if (prog.esRecurrente == false) {
    final DateTime? inicio = prog.fechaInicioVigencia?.toDate().toLocal();
    if (inicio == null) return null;
    
    if (inicio.isBefore(DateTime(now.year, now.month, now.day))) return null;
    
    DateTime scheduledTime = DateTime(inicio.year, inicio.month, inicio.day, hour, minute);

    if (scheduledTime.isAfter(now)) {
      return scheduledTime;
    }
    return null; 
  }

  // 2. Caso RECURRENTE (Semanal/Indefinido)
  final scheduledDays = prog.diasOperacion?.map((d) => _dayMapping[d]).where((d) => d != null).cast<int>().toList() ?? [];
  if (scheduledDays.isEmpty) return null;

  // Busca el próximo día de la semana
  for (int i = 0; i <= 7; i++) {
    final targetDate = now.add(Duration(days: i));
    final dartDayIndex = targetDate.weekday; 

    if (scheduledDays.contains(dartDayIndex)) {
      // Crea el DateTime con la fecha encontrada y la hora del horario.
      DateTime scheduledTime = DateTime(targetDate.year, targetDate.month, targetDate.day, hour, minute);
      
      // Asegurarse de que si es HOY (i=0), la hora no haya pasado.
      if (i == 0 && scheduledTime.isBefore(now)) {
        continue; // Buscar el siguiente día
      }
      return scheduledTime;
    }
  }

  return null;
}


/// Devuelve true si la aplicación tiene TODOS los permisos para iniciar el tracking en BG.
Future<bool> _isReadyForAutoSchedule() async {
  // 1. Verificar/Solicitar Permisos de Notificación
  bool notifEnabled = await checkAndRequestNotificationPermission(context);
  if (!notifEnabled) return false;

  // 2. Verificar Servicio de Ubicación (NO solicitamos abrir la configuración aquí, solo verificamos)
  bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Los servicios de ubicación están deshabilitados. Actívelos.')),
    );
    // Abrir configuración para que el usuario pueda arreglarlo ahora
    await Geolocator.openLocationSettings(); 
    return false;
  }

  // 3. Verificar Permiso de Ubicación en Segundo Plano (Always)
  LocationPermission permission = await Geolocator.checkPermission();
  
  // Si se niega o está en whileInUse, intentar pedir 'Always'
  if (permission == LocationPermission.denied || permission == LocationPermission.whileInUse) {
    
    // Pide Always. Si el usuario niega 'Always', pedirá abrir la configuración.
    permission = await Geolocator.requestPermission(); 
  }

  // Verificar resultado final del permiso de Ubicación: debe ser ALWAYS
  if (permission != LocationPermission.always) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Se requiere ubicación en SEGUNDO PLANO (Permiso "Siempre") para la auto-programación. Actívelo en configuración.')),
    );
    if (permission == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
    }
    return false;
  }
  
  // 4. Verificar/Solicitar Ignorar Optimización de Batería
  final bool batteryOptIgnored = await requestIgnoreBatteryOptimization(context);
  if (!batteryOptIgnored) {
    // requestIgnoreBatteryOptimization ya muestra el SnackBar
    return false;
  }

  return true; // ¡Todo listo!
}


Future<void> autoScheduleRoute(ProgramacionModel prog,RouteModel ruta) async {

  final bool isReady = await _isReadyForAutoSchedule();
  if (!isReady) {
    print(">>> [SCHEDULER] Cancelando programación: Faltan permisos críticos.");
    return;
  }

  int alarmIdBase = prog.id.hashCode; 
  
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_autoScheduledKey, prog.id);

  setState(() {
      _autoScheduledProgramId = prog.id; 
  });
  
  for (int i = 0; i < 100; i++) {
     await AndroidAlarmManager.cancel(alarmIdBase + i);
  }
  print(">>> [SCHEDULER] Canceladas alarmas previas para la ruta ${ruta.nombre}. Programando nueva(s).");
  
  final List<dynamic>? horarios = ruta.horarios;
  if (horarios == null || horarios.isEmpty) {
      print(">>> [SCHEDULER] No hay horarios para programar.");
      return;
  }

  int alarmIdCounter = alarmIdBase; 

  for (final rawHorario in horarios) {
    final horario = rawHorario as Map<String, dynamic>;
    
    final nextStartTime = _getNextSingleOccurrence(prog, horario);
    
    if (nextStartTime == null) {
      print(">>> [SCHEDULER] No se encontró la próxima fecha de inicio para el horario ${horario['inicio']}.");
      continue;
    }

    await AndroidAlarmManager.oneShotAt(
      nextStartTime,
      alarmIdCounter, // Usamos el ID base para el inicio
      autoStartStopCallback,
      alarmClock: true,
      wakeup: true,
      params: {
        'action': 'INICIAR',
        'programacionId': prog.id,
        'horario': horario,
        'rutaNombre': ruta.nombre,
        'isRecurrent': prog.esRecurrente, // 👈 Pasamos el indicador de recurrencia
      },
    );
    print(">>> [SCHEDULER] Programada PRÓXIMA INICIO ${ruta.nombre} para: $nextStartTime (ID: $alarmIdCounter)");
    alarmIdCounter += 2;
  }
  
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text("Programación automática activada para la ruta ${ruta.nombre}.")),
  );
}


//

  void iniciarRuta(ProgramacionModel programacion, Map<String, dynamic> horario) async {
    print(">>> [iniciarRuta] Ejecutando con programación: ${programacion.id}");

    try {

      bool notifEnabled = await checkAndRequestNotificationPermission(context);
      if (!notifEnabled) {
        print(">>> Notificaciones deshabilitadas, cancelando inicio de ruta.");
        return;
      }

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      print(">>> Servicio de ubicación habilitado? $serviceEnabled");
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Los servicios de ubicación están deshabilitados. Por favor, actívelos.')),
        );
        await Geolocator.openLocationSettings();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      print(">>> Permiso inicial: $permission");

      if (permission == LocationPermission.denied) {
        print(">>> Solicitando permiso de ubicación...");
        permission = await Geolocator.requestPermission();
        print(">>> Resultado de solicitar permiso: $permission");

        if (permission == LocationPermission.denied) {
          print(">>> Usuario negó permiso.");
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Los permisos de ubicación fueron denegados.')),
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print(">>> Permiso denegado permanentemente.");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Los permisos de ubicación fueron denegados permanentemente. Actívelos desde la configuración.')),
        );
        await Geolocator.openAppSettings();
        return;
      }

      if (permission == LocationPermission.whileInUse) {
        print(">>> Solo whileInUse, se requiere Always.");
        LocationPermission newPermission = await Geolocator.requestPermission();
        print(">>> Resultado al pedir Always: $newPermission");

        if (newPermission != LocationPermission.always) {
          print(">>> Usuario no aceptó Always, abriendo configuración de app.");
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Se requiere permiso de ubicación en segundo plano para transmitir la ruta. Actívelo en configuración.')),
          );
          await Geolocator.openAppSettings();
          return;
        }
      }

      final bool batteryOptIgnored = await requestIgnoreBatteryOptimization(context);

      if (!batteryOptIgnored) {
        print(">>> Optimización de batería no ignorada. Cancelando inicio de ruta.");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se puede iniciar la ruta hasta que se conceda el permiso de batería.')),
        );
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isRutaEnProgreso', true);
      await prefs.setString('rutaActivaId', programacion.id); // Guardamos el ID
      await prefs.setString('horarioActivoJson', jsonEncode(horario));
      
      print(">>> Permisos OK. Iniciando lógica de ruta...");
      setState(() {
        _isRutaEnProgreso = true;
        _rutaActiva = programacion;
        _horarioActivo = horario;
      });

      print(">>> Iniciando seguimiento de ruta en Firestore...");
      await _firestoreService.iniciarSeguimientoDeRuta(programacion);

      print(">>> Ruta iniciada correctamente 🚍");

    } catch (e, stack) {
      print(">>> ERROR en iniciarRuta: $e");
      print(">>> Stacktrace: $stack");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al iniciar la ruta: $e')),
      );
    }
  }


  Future<void> finalizarRuta() async {


    await _firestoreService.actualizarRegistroHistorial();

    if (_rutaActiva != null) {
      await _firestoreService.finalizarSeguimientoDeRuta(_rutaActiva!.vehiculoId.id,_rutaActiva!.rutaId);
    }

    setState(() {
      _isRutaEnProgreso = false;
      _rutaActiva = null;
      _horarioActivo = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              const Text(
                'Seleccionar Ruta Programada',
                style: TextStyle(fontSize: 16, color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
           
              Expanded(
                child: FutureBuilder<List<ProgramacionDetallada>>(
                  future: _firestoreService.getProgramacionesDelConductor(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(child: Text('No hay programaciones disponibles.'));
                    }
                    
                    final programaciones = snapshot.data!;
                    return ListView.builder(
                      itemCount: programaciones.length,
                      itemBuilder: (context, index) {
                        final programacion = programaciones[index];

                        if (_isRutaEnProgreso && programacion.programacion.id == _rutaActiva!.id) {
                          return Column(
                            children: [
                              CardProgramacion(
                              programacion: programacion.programacion,
                              ruta: programacion.ruta,
                              isRutaEnProgreso: true, // Siempre true en este bloque
                              // Pasamos el estado de autoprogramación para que el Card sepa si DEBE
                              // mostrar el botón de "Auto-Programar" (aunque estará deshabilitado)
                              isAutoScheduled: _autoScheduledProgramId == programacion.programacion.id,
                                                              // Estos dos callbacks no son necesarios aquí:
                                                              onAutoSchedule: null, 
                                                              onAutoCancelSchedule: null,
                              ),
                              RutaEnProgresoContainer(
                                programacion: programacion.programacion, horarioActivo: _horarioActivo!,onFinalizar: finalizarRuta),
                            ],
                          );
                        }else { // 👈 AGREGAR ESTE 'ELSE'
                            // Si la ruta NO está activa, mostramos la tarjeta normal con botones de inicio.
                            return CardProgramacion(
                            programacion: programacion.programacion,
                            ruta: programacion.ruta,
                            isRutaEnProgreso: _isRutaEnProgreso, // Será false para esta tarjeta
                            onIniciarRuta: iniciarRuta,
                            onAutoSchedule: autoScheduleRoute, // 👈 Pasar autoScheduleRoute
                            onAutoCancelSchedule: autoCancelSchedule, // 👈 Pasar autoCancelSchedule
                            isAutoScheduled: _autoScheduledProgramId == programacion.programacion.id,
                            );
                            }
                      },
                    );
                  },
                ),
              ),

              const SizedBox(height: 40),

            ],
          ),
        ),
      ),
    );
  }
}