import 'dart:async';
import 'dart:ui';

import 'package:app_transportes_unap_conductor/drivers/views/home_screen.dart';
import 'package:app_transportes_unap_conductor/utils/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import 'auth/views/login_screen.dart';

// ViewModels y pantallas
import 'students/viewmodels/account_view_model.dart';
import 'students/viewmodels/settings_view_model.dart';
import 'services/firestore_service.dart';
import 'package:flutter_background_service/flutter_background_service.dart';

import 'utils/theme.dart';

final FirebaseAuth _auth = FirebaseAuth.instance;

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  try {

    DartPluginRegistrant.ensureInitialized(); 


  if (service is AndroidServiceInstance) {
      service.setAsForegroundService();
      service.on('setAsForeground').listen((event) {
        service.setAsForegroundService();
      });
      service.on('setAsBackground').listen((event) {
        service.setAsBackgroundService();
      });
    }


    await Firebase.initializeApp();
    final DatabaseReference databaseRef =
        FirebaseDatabase.instance.ref('bus_activo');
        
    final DatabaseReference historialRef = FirebaseDatabase.instance.ref('historial_rutas');


    Timer? _timer;

    service.on('iniciar_actualizacion').listen((event) async {
      final busId = event?['busId'] as String?;
      final paraderosJson = event?['paraderosJson'] as List<dynamic>?;
      if (busId == null || paraderosJson == null) return;

      _timer?.cancel();


      final paraderosData = await Future.wait(paraderosJson.map((punto) async {
        final paraderoId = punto['paradero_id'];
        final orden = punto['orden'];
        final paraderoRef = FirebaseFirestore.instance.collection("paraderos").doc(paraderoId);
        final paraderoDoc = await paraderoRef.get();
        final paraderoData = paraderoDoc.data() as Map<String, dynamic>;
        return {
          'orden': orden,
          'id': paraderoId,
          'latitud': paraderoData['latitud'],
          'longitud': paraderoData['longitud'],
          'nombre': paraderoData['nombre'],
        };
      }));

      final int totalParaderos = paraderosData.length;
      final primerParaderoInfo = paraderosData.firstWhere((p) => p['orden'] == 1, orElse: () => {});
      final ultimoParaderoInfo = paraderosData.firstWhere((p) => p['orden'] == totalParaderos, orElse: () => {});

      _timer = Timer.periodic(const Duration(seconds: 8), (timer) async {

        try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.bestForNavigation,
        );


        final busDataSnapshot = await databaseRef.child(busId).get();
        final busData = busDataSnapshot.value as Map<dynamic, dynamic>?;

        if (busData != null) {
          int paraderosRecorridos = busData['paraderos_recorridos'] ?? 0;
          String? proximoParaderoNombre = busData['proximo_paradero_nombre'];
          double? proximoParaderoLat = busData['proximo_paradero_latitud'];
          double? proximoParaderoLon = busData['proximo_paradero_longitud'];
          int vueltas = busData['vueltas'] ?? 1;

          final proximoParaderoInfo = paraderosData.firstWhere(
            (p) => p['nombre'] == proximoParaderoNombre,
            orElse: () => {},
          );

          if (proximoParaderoInfo.isNotEmpty) {
            double distancia = Geolocator.distanceBetween(
              position.latitude,
              position.longitude,
              proximoParaderoInfo['latitud'],
              proximoParaderoInfo['longitud'],
            );

            if (distancia < 50) {
              try {
                HttpsCallable callable = FirebaseFunctions.instance.httpsCallable('notifyUsersAtStop');
                final result = await callable.call({
                  'paraderoId': proximoParaderoInfo['id'],
                  'busId': busId,
                  'paraderoNombre': proximoParaderoInfo['nombre']
                });
                print('Respuesta de la Cloud Function: ${result.data}');
              } catch (e) {
                print('Error al llamar a la Cloud Function: $e');
              }

              if (proximoParaderoInfo['id'] == ultimoParaderoInfo['id']) {
                paraderosRecorridos++;
                proximoParaderoNombre = primerParaderoInfo.isNotEmpty ? primerParaderoInfo['nombre'] : null;
                proximoParaderoLat = primerParaderoInfo.isNotEmpty ? primerParaderoInfo['latitud'] : null;
                proximoParaderoLon = primerParaderoInfo.isNotEmpty ? primerParaderoInfo['longitud'] : null;
              } else if (proximoParaderoInfo['id'] == primerParaderoInfo['id']) {
                vueltas++;
                paraderosRecorridos = 1;

                final siguienteParaderoInfo = paraderosData.firstWhere(
                  (p) => p['orden'] == 2,
                  orElse: () => {},
                );
                proximoParaderoNombre = siguienteParaderoInfo.isNotEmpty ? siguienteParaderoInfo['nombre'] : null;
                proximoParaderoLat = siguienteParaderoInfo.isNotEmpty ? siguienteParaderoInfo['latitud'] : null;
                proximoParaderoLon = siguienteParaderoInfo.isNotEmpty ? siguienteParaderoInfo['longitud'] : null;
              } else {
                paraderosRecorridos++;
                final proximoOrden = (proximoParaderoInfo['orden'] as int) + 1;
                final siguienteParaderoInfo = paraderosData.firstWhere(
                  (p) => p['orden'] == proximoOrden,
                  orElse: () => {},
                );

                if (siguienteParaderoInfo.isNotEmpty) {
                  proximoParaderoNombre = siguienteParaderoInfo['nombre'];
                  proximoParaderoLat = siguienteParaderoInfo['latitud'];
                  proximoParaderoLon = siguienteParaderoInfo['longitud'];
                } else {
                  proximoParaderoNombre = primerParaderoInfo.isNotEmpty ? primerParaderoInfo['nombre'] : null;
                  proximoParaderoLat = primerParaderoInfo.isNotEmpty ? primerParaderoInfo['latitud'] : null;
                  proximoParaderoLon = primerParaderoInfo.isNotEmpty ? primerParaderoInfo['longitud'] : null;
                }
              }
            }

            await databaseRef.child(busId).update({
              'ultima_latitud': position.latitude,
              'ultima_longitud': position.longitude,
              'velocidad_actual': position.speed,
              'ultima_fecha_ubicacion': ServerValue.timestamp,
              'paraderos_recorridos': paraderosRecorridos,
              'proximo_paradero_nombre': proximoParaderoNombre,
              'proximo_paradero_latitud': proximoParaderoLat,
              'proximo_paradero_longitud': proximoParaderoLon,
              'vueltas': vueltas,
            });

            await historialRef.child(event?['historialId']!).update({
              'vueltas': vueltas,
            });
          }
        }

        } catch (e) {
          // Si algo falla, lo imprimimos en la consola pero NO detenemos el timer.
          print("❌ [Timer 8s] ERROR al obtener ubicación: $e");
        }



      });
      print(">>> [DEBUG] Timer de ubicación de 8s CREADO.");


    });

    service.on('stop').listen((event) {

    _timer?.cancel();

    _timer = null;

    print("✅ Timer detenido, servicio sigue vivo");

    //NotificationService.cancelTrackingNotification();

    });

    service.on('stop_service').listen((event) async {
     // _positionSubscription?.cancel();
     // _positionSubscription = null;

      _timer?.cancel();

      _timer = null;

      //NotificationService.cancelTrackingNotification();
      print("🛑 Servicio detenido completamente");
      await service.stopSelf();
    });

    service.on('onTaskRemoved').listen((event) async {
     // _positionSubscription?.cancel();
      //_positionSubscription = null;

          _timer?.cancel();

    _timer = null;
     // NotificationService.cancelTrackingNotification();
      print("🛑 App cerrada -> deteniendo servicio");
      await service.stopSelf();
    });
    service.invoke('ready');

    print(">>> [onStart] - Servicio en segundo plano completamente inicializado y listo.");
  } catch (e, s) {
    print("❌ Error en onStart: $e\n$s");
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FMTCObjectBoxBackend().initialise();
  await FMTCStore('mapStore').manage.create();
  await NotificationService.init();
  await Firebase.initializeApp();
  await AndroidAlarmManager.initialize();

  runApp(const MyApp());
}


@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return MultiProvider(
      providers: [
        StreamProvider<User?>(
          create: (_) => _auth.authStateChanges(),
          initialData: _auth.currentUser,
        ),
        ChangeNotifierProxyProvider<User?, SettingsViewModel>(
          create: (_) =>
              SettingsViewModel(firestoreService: firestoreService),
          update: (_, user, settingsViewModel) {
            if (user != null) {
              settingsViewModel!.init(user.uid);
            } else {
              settingsViewModel!.reset();
            }
            return settingsViewModel;
          },
        ),
        ChangeNotifierProxyProvider<User?, AccountViewModel>(
          create: (_) => AccountViewModel(),
          update: (_, user, accountViewModel) {
            if (user != null) {
              accountViewModel!.init(user.uid);
            } else {
              accountViewModel!.reset();
            }
            return accountViewModel;
          },
        ),
      ],
      child: MaterialApp(
        title: 'App Transportes UNAP',
        theme: AppTheme.lightTheme,
        home: const AuthWrapper(),
        routes: {
          '/home': (context) => const HomeScreen(),
          '/login': (context) => const LoginScreen(),
        },
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          final User user = snapshot.data!;
          return RoleBasedRedirect(user: user);
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}

class RoleBasedRedirect extends StatelessWidget {
  final User user;
  const RoleBasedRedirect({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return FutureBuilder<String?>(
      future: firestoreService.getRoleByUid(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(
                      'Error al obtener el rol del usuario: ${snapshot.error}')),
            );
          });
          _auth.signOut();
          return const LoginScreen();
        }

        final String? userRole = snapshot.data;
        if (userRole == 'conductor') {
          return const HomeScreen();
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text(
                      'No tienes los permisos necesarios para acceder como conductor.')),
            );
          });
          _auth.signOut();
          return const LoginScreen();
        }
      },
    );
  }
}
