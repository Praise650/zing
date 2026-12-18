import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Labels of every semantics node, top to bottom, as a screen reader walks
/// them.
List<String> _readingOrder(WidgetTester tester) {
  final labels = <String>[];
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label.split('\n').first);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(tester.getSemantics(find.byType(Scaffold).first));
  return labels;
}

void main() {
  group('keyboard focus order', () {
    testWidgets('Tab moves email, then password, on sign in', (tester) async {
      await pumpZing(tester, location: '/sign-in');

      await tester.tap(find.byType(TextField).first);
      await tester.pump();
      FocusNode focused() => FocusManager.instance.primaryFocus!;
      final first = focused();
      expect(first.context, isNotNull);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final second = focused();
      expect(second, isNot(first));
      expect(
        tester.getTopLeft(find.byType(TextField).at(1)).dy,
        greaterThan(tester.getTopLeft(find.byType(TextField).first).dy),
      );
    });

    testWidgets('Shift+Tab goes back to the previous field', (tester) async {
      await pumpZing(tester, location: '/sign-in');
      await tester.tap(find.byType(TextField).first);
      await tester.pump();
      final first = FocusManager.instance.primaryFocus;

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();

      expect(FocusManager.instance.primaryFocus, first);
    });
  });

  group('screen reader order', () {
    testWidgets('sign in reads top to bottom', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpZing(tester, location: '/sign-in');

      final order = _readingOrder(tester);
      int at(String label) => order.indexWhere((l) => l == label);
      expect(at('Email'), greaterThanOrEqualTo(0));
      expect(at('Email'), lessThan(at('Password')));
      expect(at('Password'), lessThan(at('Sign in')));
      handle.dispose();
    });

    testWidgets('home reads greeting before the study sections', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpZing(tester);

      final order = _readingOrder(tester);
      int at(String label) => order.indexWhere((l) => l.contains(label));
      expect(at('Recent'), greaterThanOrEqualTo(0));
      expect(at('Recent'), greaterThan(at('Good')));
      handle.dispose();
    });

    testWidgets('quiz reads the question before its options', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpZing(tester, location: '/quiz/cell-biology');

      final order = _readingOrder(tester);
      final question = order.indexWhere((l) => l.contains('?'));
      expect(question, greaterThanOrEqualTo(0));
      expect(order.length, greaterThan(question + 1));
      handle.dispose();
    });
  });
}
