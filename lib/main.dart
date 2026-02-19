// lib/main.dart
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'screens/splash_screen.dart';
import 'screens/register_screen.dart';
import 'theme_provider.dart';
import 'services/auth_service.dart';
import 'services/push_notification_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await _requestNotificationPermission();
  FirebaseMessaging.instance.onTokenRefresh.listen(
    (newToken) => print('🔄 New Token: $newToken'),
  );
  await AuthService.loadTokens();
  await PushNotificationService.initialize();
  await PushNotificationService.registerDevice();
  await _printInitialFcmToken();

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: '9m² Coffee',
          theme: themeProvider.lightTheme,
          darkTheme: themeProvider.darkTheme,
          themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: const SplashScreen(),
          routes: {
            '/register_screen': (context) => const RegisterScreen(), // 👈 à remplacer par ta vraie page login
          },
        );
      },
    );
  }
}

Future<void> _requestNotificationPermission() async {
  final settings = await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    announcement: false,
    carPlay: false,
    criticalAlert: false,
    provisional: false,
  );
  print('📣 Notification permission: ${settings.authorizationStatus}');
}

Future<void> _printInitialFcmToken() async {
  try {
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      print('🔥 FCM Token: $token');
    } else {
      print('⚠️ Aucun token FCM disponible pour le moment.');
    }
  } on PlatformException catch (e) {
    if (Platform.isIOS && e.code == 'firebase_messaging/apns-token-not-set') {
      print('⚠️ Token APNS non disponible (émulateur ou appareil non configuré).');
      print('ℹ️ Le token FCM sera disponible une fois le token APNS configuré.');
    } else {
      print('❌ Erreur lors de la récupération du token FCM: ${e.message}');
    }
  } catch (e) {
    print('❌ Erreur inattendue lors de la récupération du token FCM: $e');
  }
}
