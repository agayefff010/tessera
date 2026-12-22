import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/firebase_options.dart';
import 'package:tessera/routes/app_routes.dart';
import 'package:tessera/services/notification_service.dart';

void main() {
  test('notification constants match Android FCM configuration', () {
    expect(NotificationService.allUsersTopic, 'tessera_all_users');
    expect(
      NotificationService.generalChannelId,
      'tessera_general_notifications',
    );
    expect(NotificationService.generalChannelName, 'Tessera Bildirişləri');
    expect(
      NotificationService.generalChannelDescription,
      isNotEmpty,
    );
  });

  test('DefaultFirebaseOptions.android.appId matches az.tessera.app config', () {
    expect(
      DefaultFirebaseOptions.android.appId,
      '1:713752539408:android:2412ca25ddfc7194bdb595',
    );
  });

  test('encodePayload and decodePayload round-trip and handle invalid input', () {
    final encoded = NotificationService.encodePayload({
      'route': AppRoutes.cart,
      'title': 'Yeni endirim',
      'count': 2,
    });
    expect(
      NotificationService.decodePayload(encoded),
      {'route': AppRoutes.cart, 'title': 'Yeni endirim', 'count': 2},
    );

    expect(NotificationService.decodePayload(null), isEmpty);
    expect(NotificationService.decodePayload('   '), isEmpty);
    expect(NotificationService.decodePayload('{invalid-json'), isEmpty);
    expect(NotificationService.decodePayload('[1,2,3]'), isEmpty);
  });

  test('resolveRouteFromData allows known routes and defaults safely', () {
    expect(
      NotificationService.resolveRouteFromData({'route': AppRoutes.cart}),
      AppRoutes.cart,
    );
    expect(
      NotificationService.resolveRouteFromData({'route': AppRoutes.search}),
      AppRoutes.search,
    );
    expect(
      NotificationService.resolveRouteFromData({
        'route': AppRoutes.aiOutfitGenerate,
      }),
      AppRoutes.aiOutfitGenerate,
    );
    expect(
      NotificationService.resolveRouteFromData({
        'route': ' ${AppRoutes.notifications} ',
      }),
      AppRoutes.notifications,
    );
    expect(
      NotificationService.resolveRouteFromData({'route': '/unknown/route'}),
      AppRoutes.notifications,
    );
    expect(
      NotificationService.resolveRouteFromData(const {}),
      AppRoutes.notifications,
    );
  });

  test('initialize is a safe no-op on non-Android platforms', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await NotificationService.initialize();
      expect(NotificationService.currentToken, isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }

    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await NotificationService.initialize();
      expect(NotificationService.currentToken, isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
