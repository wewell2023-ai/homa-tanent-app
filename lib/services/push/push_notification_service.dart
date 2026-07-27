import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/push_config.dart';
import '../../firebase_options.dart';
import 'push_api_service.dart';

typedef PushTapHandler = void Function(String? deepLink);

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  return PushNotificationService(ref.read(pushApiServiceProvider));
});

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (!PushConfig.enabled) return;
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

class PushNotificationService {
  PushNotificationService(this._api);

  final PushApiService _api;
  FirebaseMessaging? _messaging;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _currentToken;
  PushTapHandler? _onTap;

  static bool _initialized = false;

  Future<bool> initialize({PushTapHandler? onTap}) async {
    if (!PushConfig.enabled || _initialized) {
      return _initialized;
    }

    _onTap = onTap;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _messaging = FirebaseMessaging.instance;
    } catch (e) {
      debugPrint('Firebase init skipped: $e');
      return false;
    }

    if (Platform.isAndroid) {
      const channel = AndroidNotificationChannel(
        'operational_alerts',
        'Building alerts',
        description: 'Maintenance, reservations, and building updates',
        importance: Importance.high,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          _onTap?.call(payload);
        }
      },
    );

    final messaging = _messaging!;
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpened);
    messaging.onTokenRefresh.listen(_onTokenRefresh);

    _initialized = true;
    return true;
  }

  Future<bool> requestPermission() async {
    if (!_initialized || _messaging == null) return false;

    final settings = await _messaging!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  Future<String?> registerWithBackend() async {
    if (!_initialized) return null;

    final allowed = await requestPermission();
    if (!allowed) return null;

    final token = await _messaging!.getToken();
    if (token == null || token.isEmpty) return null;

    _currentToken = token;
    await _api.registerToken(token);
    return token;
  }

  Future<void> unregisterFromBackend() async {
    final token = _currentToken ?? await _messaging!.getToken();
    if (token != null && token.isNotEmpty) {
      try {
        await _api.removeToken(token);
      } catch (_) {
        // Best effort on logout.
      }
    }
    _currentToken = null;
    await _messaging!.deleteToken();
  }

  Future<void> _onTokenRefresh(String token) async {
    _currentToken = token;
    try {
      await _api.registerToken(token);
    } catch (e) {
      debugPrint('FCM token refresh registration failed: $e');
    }
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    final deepLink = message.data['deep_link'] as String?;

    if (notification == null) return;

    const androidDetails = AndroidNotificationDetails(
      'operational_alerts',
      'Building alerts',
      channelDescription: 'Operational building notifications',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: deepLink,
    );
  }

  void _onMessageOpened(RemoteMessage message) {
    final deepLink = message.data['deep_link'] as String?;
    if (deepLink != null && deepLink.isNotEmpty) {
      _onTap?.call(deepLink);
    }
  }

  Future<void> handleInitialMessage() async {
    if (!_initialized) return;

    final message = await _messaging!.getInitialMessage();
    if (message != null) {
      _onMessageOpened(message);
    }
  }
}
