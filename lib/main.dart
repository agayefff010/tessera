
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'services/notification_service.dart';
import 'bootstrap/app_bootstrap.dart';
import 'routes/app_routes.dart';
import 'screens/splash_video_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase-i başladırıq
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Bildiriş sistemini başladırıq
  await NotificationService.initialize();

  // Mövcud bootstrap
  AppBootstrap.instance.start();

  runApp(const MyApp());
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
