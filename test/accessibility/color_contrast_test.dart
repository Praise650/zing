import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zing/app/theme/app_colors.dart';

/// WCAG contrast of every text and surface pairing the app uses, computed from
/// the color tokens. The screen-level guideline samples rendered pixels, which
/// gives false results for text inside a large touch area, so this covers the
/// real design colors directly.
double _ratio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + .05) / (lo + .05);
}

void main() {
  const min = 4.5;
  final themes = {'light': AppColors.light, 'dark': AppColors.dark};

  for (final entry in themes.entries) {
    final c = entry.value;
    final pairs = <String, (Color, Color)>{
      'primary text on background': (c.textPrimary, c.background),
      'primary text on surface': (c.textPrimary, c.surface),
      'secondary text on background': (c.textSecondary, c.background),
      'secondary text on surface': (c.textSecondary, c.surface),
      'secondary text on selected pill': (c.textSecondary, c.primarySurface),
      'link on background': (c.primary, c.background),
      'link on surface': (c.primary, c.surface),
      'selected pill text': (c.primaryDark, c.primarySurface),
      'primary button label': (c.onPrimary, c.primary),
      'tonal button label': (c.primaryDark, c.primarySurface),
      'success badge': (c.successText, c.successSurface),
      'warning badge': (c.warningText, c.warningSurface),
      'error badge': (c.errorText, c.errorSurface),
      'info badge': (c.infoText, c.infoSurface),
      'error text on surface': (c.errorText, c.surface),
      'error text on background': (c.errorText, c.background),
      'danger button label': entry.key == 'dark'
          ? (c.onPrimary, c.error)
          : (Colors.white, c.errorText),
    };
    for (final p in pairs.entries) {
      test('${entry.key}: ${p.key} is at least $min:1', () {
        expect(
          _ratio(p.value.$1, p.value.$2),
          greaterThanOrEqualTo(min),
          reason: '${p.key} (${entry.key})',
        );
      });
    }
  }
}
