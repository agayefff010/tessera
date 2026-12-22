import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/tarz/theme/tarz_colors.dart';
import 'package:tessera/tarz/theme/tarz_theme.dart';
import 'package:tessera/tarz/widgets/tarz_flash_message.dart';

Widget _buildHost({
  required ThemeData theme,
  required VoidCallback? onTapBehind,
  required void Function(BuildContext) onContext,
}) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(
      body: Builder(
        builder: (context) {
          onContext(context);
          return Center(
            child: ElevatedButton(
              onPressed: onTapBehind,
              child: const Text('Behind'),
            ),
          );
        },
      ),
    ),
  );
}

void main() {
  for (final themeCase in [
    (name: 'light', theme: TarzTheme.light(), colors: TarzThemeColors.light),
    (name: 'dark', theme: TarzTheme.dark(), colors: TarzThemeColors.dark),
  ]) {
    for (final message in ['Səbətə əlavə edildi', 'Ölçü seçin']) {
      testWidgets(
        'renders "$message" with decorated card and transitions in ${themeCase.name} theme',
        (tester) async {
          late BuildContext hostContext;
          var behindTapped = false;

          await tester.pumpWidget(
            _buildHost(
              theme: themeCase.theme,
              onTapBehind: () => behindTapped = true,
              onContext: (ctx) => hostContext = ctx,
            ),
          );

          TarzFlashMessage.show(hostContext, message);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          final messageFinder = find.text(message);
          expect(messageFinder, findsOneWidget);

          final textWidget = tester.widget<Text>(messageFinder);
          expect(textWidget.style?.color, themeCase.colors.ink);
          expect(textWidget.style?.fontSize, 13);
          expect(textWidget.style?.fontWeight, FontWeight.w500);

          final containerFinder = find.ancestor(
            of: messageFinder,
            matching: find.byType(Container),
          );
          expect(containerFinder, findsWidgets);
          final cardContainer = tester.widget<Container>(containerFinder.first);
          final decoration = cardContainer.decoration! as BoxDecoration;
          expect(
            decoration.color,
            themeCase.colors.surface.withValues(alpha: 0.93),
          );
          expect(decoration.border, isA<Border>());
          expect(
            (decoration.border! as Border).top.color,
            themeCase.colors.border,
          );
          expect(decoration.borderRadius, BorderRadius.circular(14));

          expect(
            find.ancestor(
              of: messageFinder,
              matching: find.byType(BackdropFilter),
            ),
            findsOneWidget,
          );
          expect(
            find.ancestor(
              of: messageFinder,
              matching: find.byType(ClipRRect),
            ),
            findsOneWidget,
          );
          expect(
            find.ancestor(
              of: messageFinder,
              matching: find.byType(FadeTransition),
            ),
            findsWidgets,
          );
          expect(
            find.ancestor(
              of: messageFinder,
              matching: find.byType(ScaleTransition),
            ),
            findsWidgets,
          );
          expect(
            find.ancestor(
              of: messageFinder,
              matching: find.byType(SlideTransition),
            ),
            findsWidgets,
          );
          expect(
            find.ancestor(
              of: messageFinder,
              matching: find.byType(IgnorePointer),
            ),
            findsWidgets,
          );

          // Taps pass through IgnorePointer to the widget behind the overlay.
          await tester.tap(find.text('Behind'));
          expect(behindTapped, isTrue);

          // Advance past default visibleFor (1200ms) + reverseDuration (200ms).
          await tester.pump(const Duration(milliseconds: 1200));
          await tester.pump(const Duration(milliseconds: 250));
          expect(messageFinder, findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('rapid double show replaces cleanly without errors', (
    tester,
  ) async {
    late BuildContext hostContext;

    await tester.pumpWidget(
      _buildHost(
        theme: TarzTheme.light(),
        onTapBehind: null,
        onContext: (ctx) => hostContext = ctx,
      ),
    );

    TarzFlashMessage.show(hostContext, 'Ölçü seçin');
    await tester.pump();
    TarzFlashMessage.show(hostContext, 'Səbətə əlavə edildi');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Ölçü seçin'), findsNothing);
    expect(find.text('Səbətə əlavə edildi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Let the replacement auto-dismiss cleanly.
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Səbətə əlavə edildi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('replace during exit animation cleans up without errors', (
    tester,
  ) async {
    late BuildContext hostContext;

    await tester.pumpWidget(
      _buildHost(
        theme: TarzTheme.dark(),
        onTapBehind: null,
        onContext: (ctx) => hostContext = ctx,
      ),
    );

    TarzFlashMessage.show(
      hostContext,
      'Ölçü seçin',
      visibleFor: const Duration(milliseconds: 500),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 550)); // mid-reverse

    TarzFlashMessage.show(
      hostContext,
      'Səbətə əlavə edildi',
      visibleFor: const Duration(milliseconds: 500),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Ölçü seçin'), findsNothing);
    expect(find.text('Səbətə əlavə edildi'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Səbətə əlavə edildi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('auto-dismisses cleanly with no pending timers', (tester) async {
    late BuildContext hostContext;

    await tester.pumpWidget(
      _buildHost(
        theme: TarzTheme.light(),
        onTapBehind: null,
        onContext: (ctx) => hostContext = ctx,
      ),
    );

    TarzFlashMessage.show(hostContext, 'Səbətə əlavə edildi');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Səbətə əlavə edildi'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Səbətə əlavə edildi'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
