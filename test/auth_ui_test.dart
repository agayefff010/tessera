import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/screens/login_screen.dart';
import 'package:tessera/screens/register_screen.dart';
import 'package:tessera/screens/terms_screen.dart';
import 'package:tessera/tarz/theme/tarz_theme.dart';

Future<bool> _tapTextSpan(
  WidgetTester tester,
  RichText richText,
  String target,
) async {
  final renderObject = tester.renderObject(find.byWidget(richText));
  if (renderObject is! RenderParagraph) return false;

  final fullText = richText.text.toPlainText();
  final start = fullText.indexOf(target);
  if (start == -1) return false;

  final boxes = renderObject.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: start + target.length),
  );
  if (boxes.isEmpty) return false;

  final rect = boxes.first.toRect();
  final offset = renderObject.localToGlobal(rect.center);
  await tester.tapAt(offset);
  return true;
}

void main() {
  testWidgets(
    'LoginScreen hides Facebook login and keeps Google and Apple buttons',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TarzTheme.light(),
          home: const LoginScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Facebook ilə daxil ol'), findsNothing);
      expect(find.text('Google ilə daxil ol'), findsOneWidget);
      expect(find.text('Apple ilə daxil ol'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'RegisterScreen hides Facebook login and navigates to TermsScreen from privacy link',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TarzTheme.dark(),
          home: const RegisterScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Facebook ilə daxil ol'), findsNothing);
      expect(find.text('Google ilə daxil ol'), findsOneWidget);
      expect(find.text('Apple ilə daxil ol'), findsOneWidget);

      final consentFinder = find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().contains('Məxfilik siyasəti'),
      );
      expect(consentFinder, findsOneWidget);

      await tester.ensureVisible(consentFinder);
      await tester.pumpAndSettle();

      final richText = tester.widget<RichText>(consentFinder);
      // Sanity check the span has a TapGestureRecognizer wired up.
      TapGestureRecognizer? privacyRecognizer;
      richText.text.visitChildren((span) {
        if (span is TextSpan && span.text == 'Məxfilik siyasəti') {
          privacyRecognizer = span.recognizer as TapGestureRecognizer?;
          return false;
        }
        return true;
      });
      expect(privacyRecognizer, isNotNull);

      expect(await _tapTextSpan(tester, richText, 'Məxfilik siyasəti'), isTrue);
      await tester.pumpAndSettle();

      expect(find.byType(TermsScreen), findsOneWidget);
      expect(find.text('İstifadə şərtləri'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
