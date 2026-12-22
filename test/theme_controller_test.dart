import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/tarz/screens/tarz_profile_screen.dart';
import 'package:tessera/tarz/theme/tarz_colors.dart';
import 'package:tessera/tarz/theme/tarz_theme.dart';
import 'package:tessera/tarz/theme/tarz_theme_controller.dart';
import 'package:tessera/tarz/widgets/profile/tarz_theme_mode_switch.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TarzThemeController', () {
    setUp(() {
      TarzThemeController.instance.resetForTest(clearMemory: true);
    });

    test('defaults to light mode and toggles between light and dark', () async {
      final controller = TarzThemeController.instance;
      expect(controller.themeMode, ThemeMode.light);
      expect(controller.isDark, isFalse);

      await controller.toggle();
      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.isDark, isTrue);

      await controller.toggle();
      expect(controller.themeMode, ThemeMode.light);
      expect(controller.isDark, isFalse);
    });

    test('setDark persists and ensureLoaded restores dark mode', () async {
      final controller = TarzThemeController.instance;
      await controller.setDark(true);
      expect(controller.isDark, isTrue);

      // Simulate restart keeping storage/memory fallback intact.
      controller.resetForTest(clearMemory: false);
      expect(controller.isDark, isFalse);

      await controller.ensureLoaded();
      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.isDark, isTrue);
    });

    test('TarzTheme exposes matching TarzThemeColors extensions', () {
      final light = TarzTheme.light();
      final dark = TarzTheme.dark();

      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.extension<TarzThemeColors>()?.isDark, isFalse);
      expect(dark.extension<TarzThemeColors>()?.isDark, isTrue);
      expect(
        dark.extension<TarzThemeColors>()?.primaryButtonBg,
        isNot(equals(dark.extension<TarzThemeColors>()?.primaryButtonFg)),
      );
    });
  });

  group('TarzProfileScreen Day/Night sliding switch', () {
    setUp(() {
      TarzThemeController.instance.resetForTest(clearMemory: true);
    });

    testWidgets('supports drag left/right and tap to toggle app theme',
        (tester) async {
      Brightness? observedBrightness;

      await tester.pumpWidget(
        ListenableBuilder(
          listenable: TarzThemeController.instance,
          builder: (context, _) {
            return MaterialApp(
              theme: TarzTheme.light(),
              darkTheme: TarzTheme.dark(),
              themeMode: TarzThemeController.instance.themeMode,
              home: Scaffold(
                body: Builder(
                  builder: (innerContext) {
                    observedBrightness = Theme.of(innerContext).brightness;
                    return const TarzProfileScreen();
                  },
                ),
              ),
            );
          },
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final switchFinder = find.byType(TarzThemeModeSwitch);
      expect(find.text('Profil'), findsOneWidget);
      expect(switchFinder, findsOneWidget);
      expect(find.text('DAY MODE'), findsOneWidget);
      expect(observedBrightness, Brightness.light);
      expect(TarzThemeController.instance.isDark, isFalse);

      // Drag left → dark mode
      await tester.drag(switchFinder, const Offset(-80, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(TarzThemeController.instance.isDark, isTrue);
      expect(find.text('NIGHT MODE'), findsOneWidget);
      expect(observedBrightness, Brightness.dark);

      // Drag right → light mode
      await tester.drag(switchFinder, const Offset(80, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(TarzThemeController.instance.isDark, isFalse);
      expect(find.text('DAY MODE'), findsOneWidget);
      expect(observedBrightness, Brightness.light);

      // Tap → toggles to dark and back
      await tester.tap(switchFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(TarzThemeController.instance.isDark, isTrue);
      expect(find.text('NIGHT MODE'), findsOneWidget);
      expect(observedBrightness, Brightness.dark);

      await tester.tap(switchFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(TarzThemeController.instance.isDark, isFalse);
      expect(find.text('DAY MODE'), findsOneWidget);
      expect(observedBrightness, Brightness.light);
    });
  });
}
