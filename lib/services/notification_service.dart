import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';
import '../routes/app_routes.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return;
  }

  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (_) {}
  }

  // Android already displays notification payloads when the app is in the
  // background, so do not show a duplicate local notification here.
  debugPrint(
    '[notifications] Background message received: '
    'id=${message.messageId}, '
    'hasNotification=${message.notification != null}, '
    'data=${message.data}',
  );
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String allUsersTopic = 'tessera_all_users';
  static const String generalChannelId = 'tessera_general_notifications';
  static const String generalChannelName = 'Tessera Bildirişləri';
  static const String generalChannelDescription =
      'Ümumi bildirişlər və yeniliklər';

  static const Set<String> _allowedRoutes = <String>{
    AppRoutes.notifications,
    AppRoutes.cart,
    AppRoutes.search,
    AppRoutes.aiOutfitGenerate,
  };

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static final NavigatorObserver navigatorObserver =
      _NotificationNavigatorObserver();

  static GlobalKey<NavigatorState>? _navigatorKey;
  static bool _initialized = false;
  static Future<void>? _initFuture;
  static bool _navigationReady = false;
  static String? _pendingRoute;
  static String? _currentToken;

  static StreamSubscription<RemoteMessage>? _onMessageSubscription;
  static StreamSubscription<RemoteMessage>? _onMessageOpenedAppSubscription;
  static StreamSubscription<String>? _onTokenRefreshSubscription;

  static String? get currentToken => _currentToken;

  static bool get _isSupportedAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> initialize({
    GlobalKey<NavigatorState>? navigatorKey,
  }) async {
    // Bu buraxılışda push bildirişlər yalnız Android-də aktivdir.
    if (!_isSupportedAndroid) {
      return;
    }

    if (navigatorKey != null) {
      _navigatorKey = navigatorKey;
    }

    if (_initialized) {
      return;
    }

    final inFlight = _initFuture;
    if (inFlight != null) {
      await inFlight;
      return;
    }

    final future = _performInitialize();
    _initFuture = future;
    try {
      await future;
      _initialized = true;
    } finally {
      _initFuture = null;
    }
  }

  static Future<void> _performInitialize() async {
    final messaging = FirebaseMessaging.instance;

    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const initializationSettings = InitializationSettings(
        android: androidSettings,
      );

      await _localNotifications.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onDidReceiveNotificationResponse,
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            generalChannelId,
            generalChannelName,
            description: generalChannelDescription,
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        );

        final granted = await androidPlugin.requestNotificationsPermission();
        debugPrint(
          '[notifications] Android notification permission granted: $granted',
        );
      }
    } catch (e) {
      debugPrint('[notifications] Local notification init error: $e');
    }

    try {
      final settings = await messaging
          .requestPermission(
            alert: true,
            badge: true,
            sound: true,
          )
          .timeout(const Duration(seconds: 5));

      debugPrint(
        '[notifications] FCM permission: ${settings.authorizationStatus}',
      );
    } catch (e) {
      debugPrint('[notifications] FCM permission error: $e');
    }

    await _registerListeners(messaging);

    try {
      await messaging
          .subscribeToTopic(allUsersTopic)
          .timeout(const Duration(seconds: 8));
      debugPrint('[notifications] Subscribed to topic: $allUsersTopic');
    } catch (e) {
      debugPrint('[notifications] Topic subscription error: $e');
    }

    try {
      final token = await messaging
          .getToken()
          .timeout(const Duration(seconds: 5));
      _currentToken = token;
      debugPrint('[notifications] FCM TOKEN: $token');
    } catch (e) {
      debugPrint('[notifications] FCM getToken error: $e');
    }

    await _handleTerminatedLaunch(messaging);
  }

  static Future<void> _registerListeners(FirebaseMessaging messaging) async {
    await _onMessageSubscription?.cancel();
    _onMessageSubscription = FirebaseMessaging.onMessage.listen(
      (RemoteMessage message) {
        debugPrint(
          '[notifications] Foreground message received: id=${message.messageId}',
        );
        unawaited(_showForegroundNotification(message));
      },
    );

    await _onMessageOpenedAppSubscription?.cancel();
    _onMessageOpenedAppSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen(
      (RemoteMessage message) {
        debugPrint(
          '[notifications] Notification opened from background: '
          'id=${message.messageId}',
        );
        _handleRemoteMessageTap(message);
      },
    );

    await _onTokenRefreshSubscription?.cancel();
    _onTokenRefreshSubscription = messaging.onTokenRefresh.listen(
      (String token) {
        _currentToken = token;
        debugPrint('[notifications] FCM TOKEN refreshed: $token');
      },
    );
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    if (!_isSupportedAndroid) {
      return;
    }

    final title = _extractNotificationTitle(message);
    final body = _extractNotificationBody(message);
    if (title == null && body == null) {
      debugPrint(
        '[notifications] Skipping foreground notification with empty '
        'title and body: id=${message.messageId}',
      );
      return;
    }

    try {
      final notificationId =
          ((message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch) &
              0x7fffffff);

      const androidDetails = AndroidNotificationDetails(
        generalChannelId,
        generalChannelName,
        channelDescription: generalChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
      );
      const notificationDetails = NotificationDetails(android: androidDetails);

      await _localNotifications.show(
        notificationId,
        title,
        body,
        notificationDetails,
        payload: encodePayload(message.data),
      );
    } catch (e) {
      debugPrint('[notifications] Foreground show error: $e');
    }
  }

  static Future<void> _handleTerminatedLaunch(
    FirebaseMessaging messaging,
  ) async {
    try {
      final initialMessage = await messaging
          .getInitialMessage()
          .timeout(const Duration(seconds: 5));
      if (initialMessage != null) {
        debugPrint(
          '[notifications] App opened from terminated FCM message: '
          'id=${initialMessage.messageId}',
        );
        _handleRemoteMessageTap(initialMessage);
        return;
      }
    } catch (e) {
      debugPrint('[notifications] getInitialMessage error: $e');
    }

    try {
      final launchDetails =
          await _localNotifications.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        debugPrint(
          '[notifications] App opened from terminated local notification',
        );
        _handlePayloadTap(launchDetails?.notificationResponse?.payload);
      }
    } catch (e) {
      debugPrint('[notifications] getNotificationAppLaunchDetails error: $e');
    }
  }

  static void _onDidReceiveNotificationResponse(NotificationResponse response) {
    debugPrint(
      '[notifications] Local notification tapped: id=${response.id}',
    );
    _handlePayloadTap(response.payload);
  }

  static void _handleRemoteMessageTap(RemoteMessage message) {
    final route = resolveRouteFromData(message.data);
    _navigateToRoute(route);
  }

  static void _handlePayloadTap(String? payload) {
    final data = decodePayload(payload);
    final route = resolveRouteFromData(data);
    _navigateToRoute(route);
  }

  static void markNavigationReady() {
    _navigationReady = true;
    final pendingRoute = _pendingRoute;
    if (pendingRoute == null) {
      return;
    }

    _pendingRoute = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigatorKey?.currentState?.pushNamed(pendingRoute);
    });
  }

  static void _navigateToRoute(String route) {
    final navigator = _navigatorKey?.currentState;
    if (!_navigationReady || navigator == null) {
      _pendingRoute = route;
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigatorKey?.currentState?.pushNamed(route);
    });
  }

  static String? _extractNotificationTitle(RemoteMessage message) {
    final notificationTitle = message.notification?.title?.trim();
    if (notificationTitle != null && notificationTitle.isNotEmpty) {
      return notificationTitle;
    }
    final dataTitle = message.data['title']?.toString().trim();
    if (dataTitle != null && dataTitle.isNotEmpty) {
      return dataTitle;
    }
    return null;
  }

  static String? _extractNotificationBody(RemoteMessage message) {
    final notificationBody = message.notification?.body?.trim();
    if (notificationBody != null && notificationBody.isNotEmpty) {
      return notificationBody;
    }
    final dataBody = message.data['body']?.toString().trim();
    if (dataBody != null && dataBody.isNotEmpty) {
      return dataBody;
    }
    return null;
  }

  static String encodePayload(Map<String, dynamic> data) {
    try {
      return jsonEncode(data);
    } catch (_) {
      return jsonEncode(const <String, dynamic>{});
    }
  }

  static Map<String, dynamic> decodePayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) {
      return const <String, dynamic>{};
    }

    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return decoded.map(
          (key, value) => MapEntry(key.toString(), value),
        );
      }
    } catch (_) {
      // Malformed payload falls back to empty map / default route.
    }

    return const <String, dynamic>{};
  }

  static String resolveRouteFromData(Map<String, dynamic> data) {
    final rawRoute = data['route'];
    if (rawRoute is String) {
      final route = rawRoute.trim();
      if (_allowedRoutes.contains(route)) {
        return route;
      }
    }
    return AppRoutes.notifications;
  }
}

class _NotificationNavigatorObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (route.settings.name == AppRoutes.home) {
      NotificationService.markNavigationReady();
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute?.settings.name == AppRoutes.home) {
      NotificationService.markNavigationReady();
    }
  }
}
