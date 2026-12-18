import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zing/app/app.dart';
import 'package:zing/features/materials/data/mock_study_generator.dart';

import '../test/helpers/fakes.dart';
import '../test/helpers/in_memory_storage.dart';
import '../test/helpers/pump_app.dart';

/// The whole first-run journey through the real app and router. The system
/// file picker is faked because tests cannot drive native UI.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboard, sign up, import, study and see progress', (
    tester,
  ) async {
    HydratedBloc.storage = InMemoryStorage();
    await tester.pumpWidget(
      const ZingApp(
        picker: FakePicker(),
        generator: MockStudyGenerator(delay: Duration(milliseconds: 100)),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    // Onboarding and sign up.
    await tap(find.text('Continue'));
    await tap(find.text('Continue'));
    await tap(find.text('Get started'));
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Alex Morgan');
    await tester.enterText(fields.at(1), 'alex@uni.edu');
    await tester.enterText(fields.at(2), 'Passw0rd!');
    await tester.pumpAndSettle();
    await tap(find.textContaining('I agree'));
    await tap(zingButton('Create account'));
    expect(find.text('Alex'), findsOneWidget);

    // Import a document.
    await tap(find.text('Add material'));
    await tester.tap(find.text('Choose file'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tap(find.text('Open material'));
    expect(find.text('Biology Ch4'), findsOneWidget);

    // Rate every flashcard.
    await tap(find.text('Flashcards'));
    for (var i = 0; i < 4; i++) {
      await tap(find.text('Good'));
    }
    expect(find.text('Deck complete'), findsOneWidget);
    await tap(find.text('Done'));

    // Finish the quiz with every answer right.
    await tap(find.text('Quiz'));
    for (final answer in ['Cytoplasm', 'Oxygen', 'Mitochondrial matrix']) {
      await tap(find.text(answer));
      await tap(find.text('Check answer'));
      await tap(
        find.text(
          answer == 'Mitochondrial matrix' ? 'See results' : 'Next question',
        ),
      );
    }
    expect(find.text('100% correct'), findsOneWidget);
    await tap(find.text('Back to material'));
    await tap(find.byTooltip('Back'));

    // The session shows up in the progress tab.
    await tap(find.text('Progress'));
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('1 day'), findsNWidgets(2));
  });
}
