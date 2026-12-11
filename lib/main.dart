import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'config/app_config.dart';
import 'models/user_session.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'services/firebase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  await FirebaseService.instance.initialize();
  if (FirebaseService.instance.isFirebaseReady) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }
  runApp(const CakrawalaApp());
}

class CakrawalaApp extends StatefulWidget {
  const CakrawalaApp({super.key});

  @override
  State<CakrawalaApp> createState() => _CakrawalaAppState();
}

class _CakrawalaAppState extends State<CakrawalaApp> {
  UserSession? _session;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cakrawala Marketing & Ticketing',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0284C7),
          brightness: Brightness.light,
        ),
      ),
      home: _session == null
          ? AuthScreen(
              onAuthenticated: (session) {
                setState(() => _session = session);
              },
            )
          : HomeShell(
              user: _session!,
              onLogout: () {
                setState(() => _session = null);
              },
            ),
    );
  }
}
