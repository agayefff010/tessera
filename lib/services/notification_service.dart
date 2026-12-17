import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static Future<void> initialize() async {
    // Bu buraxılışda iOS-da push bildirişlər (APNs) aktiv deyil.
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.iOS) {
      return;
    }

    try {
      final settings = await _messaging
          .requestPermission(
            alert: true,
            badge: true,
            sound: true,
          )
          .timeout(const Duration(seconds: 5));

      debugPrint(
        'Notification permission: ${settings.authorizationStatus}',
      );

      final token = await _messaging
          .getToken()
          .timeout(const Duration(seconds: 5));

      debugPrint('FCM TOKEN: $token');

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Foreground notification received');
        debugPrint('Title: ${message.notification?.title}');
        debugPrint('Body: ${message.notification?.body}');
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('Notification clicked');
      });
    } catch (e) {
      debugPrint('Notification init error: $e');
    }
  }
}
