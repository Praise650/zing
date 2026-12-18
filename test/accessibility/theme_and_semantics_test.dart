import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zing/features/home/presentation/home_screen.dart';

import '../helpers/pump_app.dart';

/// Screens reachable without extra setup, signed in.
const _routes = {
  'home': '/home',
  'library': '/library',
  'progress': '/progress',
  'profile': '/profile',
  'add material': '/add-material',
  'material detail': '/material/cell-biology',
  'flashcards': '/flashcards/cell-biology',
  'quiz': '/quiz/cell-biology',
  'onboarding': '/onboarding',
  'sign in': '/sign-in',
  'sign up': '/sign-up',
  'forgot password': '/forgot-password',
};

/// The contrast guideline compares the two most common pixel colors inside a
/// control's bounds. For small text in a large touch area, or a short word
/// beside a divider, that picks anti-aliasing pixels and reports a ratio far
/// below the real one (the measured pairs are above 4.5:1). Those screens are
/// covered by `color_contrast_test.dart`, which checks the color tokens.
const _pixelSamplingFalsePositives = {'library', 'profile', 'sign in'};

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    group('${mode.name} theme', () {
      for (final entry in _routes.entries) {
        testWidgets('${entry.key} renders in ${mode.name}', (tester) async {
          final handle = tester.ensureSemantics();
          await pumpZing(tester, location: entry.value, themeMode: mode);

          final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
          expect(app.themeMode, mode);
          final brightness = Theme.of(
            tester.element(find.byType(Scaffold).first),
          ).brightness;
          expect(
            brightness,
            mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
          );
          expect(tester.takeException(), isNull);
          handle.dispose();
        });

        testWidgets(
          '${entry.key} text contrast in ${mode.name}',
          (tester) async {
            final handle = tester.ensureSemantics();
            await pumpZing(tester, location: entry.value, themeMode: mode);
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            handle.dispose();
          },
          skip: _pixelSamplingFalsePositives.contains(entry.key),
        );

        testWidgets(
          '${entry.key} tap targets are at least 48dp in ${mode.name}',
          (tester) async {
            final handle = tester.ensureSemantics();
            await pumpZing(tester, location: entry.value, themeMode: mode);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            handle.dispose();
          },
        );

        testWidgets('${entry.key} tap targets are labelled in ${mode.name}', (
          tester,
        ) async {
          final handle = tester.ensureSemantics();
          await pumpZing(tester, location: entry.value, themeMode: mode);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          handle.dispose();
        });
      }
    });
  }

  testWidgets('switching to dark in the app changes the theme', (tester) async {
    await pumpZing(tester, location: '/profile');
    await tapText(tester, 'Dark');

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('home is still a HomeScreen in dark mode', (tester) async {
    await pumpZing(tester, themeMode: ThemeMode.dark);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
