import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'bootstrap/app_bootstrap.dart';
import 'firebase_options.dart';
import 'routes/app_routes.dart';
import 'screens/splash_video_page.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Başlanğıc xətaları runApp()-ı bloklamasın (xüsusən iOS-da ağ ekran yaranmasın).
  AppBootstrap.instance.start();

  runApp(const MyApp());

  unawaited(_initFirebaseAndNotifications());
}

Future<void> _initFirebaseAndNotifications() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 6));
    }
  } catch (e) {
    debugPrint('[firebase] init skipped: $e');
    return;
  }

  try {
    await NotificationService.initialize();
  } catch (e) {
    debugPrint('[notifications] init skipped: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] MyApp');

    return MaterialApp(
      title: 'Tessera',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
      onGenerateRoute: AppRoutes.generateRoute,
      home: const SplashVideoPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}
