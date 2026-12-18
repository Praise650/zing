import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Pixel snapshots of the main screens. A fixed clock keeps the greeting and
/// dates stable.
///
/// Fonts render slightly differently per OS, so these are generated and checked
/// on Linux (local and CI). After an intended design change, refresh with:
///   flutter test --update-goldens test/goldens
void main() {
  final fixedNow = DateTime(2026, 12, 14, 9);

  const screens = {
    'home': '/home',
    'library': '/library',
    'progress': '/progress',
    'material_detail': '/material/cell-biology',
    'add_material': '/add-material',
  };

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final entry in screens.entries) {
      testWidgets('${entry.key} ${mode.name}', (tester) async {
        await pumpZing(
          tester,
          location: entry.value,
          themeMode: mode,
          now: () => fixedNow,
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('files/${entry.key}_${mode.name}.png'),
        );
      });
    }
  }
}
