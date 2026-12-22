import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'bootstrap/app_bootstrap.dart';
import 'firebase_options.dart';
import 'routes/app_routes.dart';
import 'screens/splash_video_page.dart';
import 'services/notification_service.dart';
import 'tarz/theme/tarz_theme.dart';
import 'tarz/theme/tarz_theme_controller.dart';

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Başlanğıc xətaları runApp()-ı bloklamasın (xüsusən iOS-da ağ ekran yaranmasın).
  AppBootstrap.instance.start();

  runApp(const MyApp());

  unawaited(TarzThemeController.instance.ensureLoaded());
  unawaited(_initFirebaseAndNotifications());
}

Future<void> _initFirebaseAndNotifications() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return;
  }

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 6));
    }
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') {
      debugPrint('[firebase] init skipped: $e');
      return;
    }
  } catch (e) {
    debugPrint('[firebase] init skipped: $e');
    return;
  }

  try {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('[notifications] background handler registration skipped: $e');
  }

  try {
    await NotificationService.initialize(navigatorKey: _navigatorKey);
  } catch (e) {
    debugPrint('[notifications] init skipped: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] MyApp');

    return ListenableBuilder(
      listenable: TarzThemeController.instance,
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          navigatorObservers: [NotificationService.navigatorObserver],
          title: 'Tessera',
          theme: TarzTheme.light(),
          darkTheme: TarzTheme.dark(),
          themeMode: TarzThemeController.instance.themeMode,
          onGenerateRoute: AppRoutes.generateRoute,
          home: const SplashVideoPage(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
