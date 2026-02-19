import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../global.dart' as globals;
import 'api_service.dart';

Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  if (kDebugMode) {
    print('📥 Message reçu en arrière-plan: ${message.messageId}');
  }
}

class PushNotificationService {
  PushNotificationService._();

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static bool _initialized = false;
  static StreamSubscription<String>? _tokenStream;
  static const String _cachedTokenKey = 'fcm_token';

  static Future<void> initialize() async {
    if (_initialized) return;
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    _initialized = true;
  }

  static Future<void> registerDevice() async {
    final hasAuthToken = await _hasValidAuthToken();
    if (!hasAuthToken) return;

    if (!_initialized) {
      await initialize();
    }

    await _requestPermission();
    final apnsReady = await _ensureApnsTokenIfNeeded();

    String? token;
    if (!Platform.isIOS || apnsReady) {
      try {
        token = await _messaging.getToken();
      } on PlatformException catch (e) {
        if (Platform.isIOS && e.code == 'firebase_messaging/apns-token-not-set') {
          if (kDebugMode) {
            print('⏳ APNS token non disponible, attente du rafraîchissement FCM.');
          }
        } else {
          rethrow;
        }
      }
      if (token != null) {
        await _syncTokenWithBackend(token);
      }
    } else if (kDebugMode) {
      print('⚠️ APNS token indisponible, attente de onTokenRefresh.');
    }

    _tokenStream ??= _messaging.onTokenRefresh.listen((event) async {
      if (kDebugMode) {
        print('🔄 Nouveau token FCM détecté : $event');
      }
      await _syncTokenWithBackend(event);
    });
  }

  static Future<void> removeTokenFromBackend() async {
    await ApiService.requestFormData(null, 'remove-fcm-token');
    await _cacheToken(null);
  }

  static Future<void> updatePushPreference(bool enabled) async {
    await ApiService.requestFormData(null, 'update-push-notification-user', fields: {
      'push_notification': enabled ? '1' : '0',
    });
  }

  static Future<void> dispose() async {
    await _tokenStream?.cancel();
    _tokenStream = null;
    _initialized = false;
  }

  static Future<void> _requestPermission() async {
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      if (kDebugMode) {
        print('🔕 Permissions de notification refusées.');
      }
    }

    if (Platform.isIOS) {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
  }

  static Future<void> _syncTokenWithBackend(String token) async {
    final cachedToken = await _getCachedToken();
    if (cachedToken == token) return;

    final response = await ApiService.requestFormData(
      null,
      'save-fcm-token',
      fields: {
        'token': token,
      },
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      await _cacheToken(token);
      if (kDebugMode) {
        print('✅ Token FCM synchronisé avec le backend');
        print('🔑 FCM token actuel : $token');
      }
    } else {
      if (kDebugMode) {
        print('⚠️ Échec de synchronisation du token FCM: ${response.body}');
      }
    }
  }

  static Future<bool> _hasValidAuthToken() async {
    final cached = globals.accessToken;
    if (cached != null && cached.isNotEmpty) {
      return true;
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return token != null && token.isNotEmpty;
  }

  static Future<void> _cacheToken(String? token) async {
    final prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove(_cachedTokenKey);
    } else {
      await prefs.setString(_cachedTokenKey, token);
    }
  }

  static Future<String?> _getCachedToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cachedTokenKey);
  }

  static Future<bool> _ensureApnsTokenIfNeeded() async {
    if (!Platform.isIOS && !Platform.isMacOS) return true;
    String? apnsToken = await _messaging.getAPNSToken();
    if (apnsToken != null) return true;
    if (kDebugMode) {
      print('⏳ Attente du token APNS...');
    }
    // Poll until APNS token becomes available or timeout after 10 seconds
    const timeout = Duration(seconds: 10);
    final end = DateTime.now().add(timeout);
    while (apnsToken == null && DateTime.now().isBefore(end)) {
      await Future.delayed(const Duration(milliseconds: 500));
      apnsToken = await _messaging.getAPNSToken();
    }
    if (apnsToken == null && kDebugMode) {
      print('⚠️ Token APNS toujours indisponible après $timeout.');
    }
    return apnsToken != null;
  }
}

