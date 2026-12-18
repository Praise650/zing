import 'package:flutter_test/flutter_test.dart';
import 'package:zing/features/flashcards/domain/flashcard.dart';
import 'package:zing/features/progress/domain/study_log.dart';

import '../../helpers/sample_log.dart';

void main() {
  final monday = DateTime(2026, 10, 12, 9);

  StudyLog review(
    StudyLog log,
    DateTime at, {
    String card = 'f1',
    ConfidenceRating rating = ConfidenceRating.good,
  }) => log.review(
    materialId: 'm',
    cardId: card,
    rating: rating,
    at: at,
    spent: const Duration(seconds: 90),
  );

  test('empty log has no statistics', () {
    const log = StudyLog();
    expect(log.averageQuizPercent, isNull);
    expect(log.currentStreak(monday), 0);
    expect(log.longestStreak, 0);
    expect(log.dueToday(monday), 0);
  });

  test('study time adds up within a day', () {
    final log = review(review(const StudyLog(), monday), monday);
    expect(log.minutesOn(monday), 3);
    expect(log.weekMinutes(monday), [3, 0, 0, 0, 0, 0, 0]);
  });

  test('rating decides when a card is due again', () {
    final log = review(const StudyLog(), monday);
    expect(log.dueToday(monday), 0);
    expect(log.dueToday(DateTime(2026, 10, 15)), 1);
  });

  test('rating a card again replaces its schedule', () {
    var log = review(const StudyLog(), monday);
    log = review(log, monday, rating: ConfidenceRating.again);
    expect(log.dueToday(monday), 1);
    expect(log.reviewedIn('m'), 1);
    expect(log.cardsReviewed, 2);
  });

  test('streak survives an unfinished today but not a missed day', () {
    final log = review(
      review(const StudyLog(), monday),
      DateTime(2026, 10, 13),
    );
    expect(log.currentStreak(DateTime(2026, 10, 14)), 2);
    expect(log.currentStreak(DateTime(2026, 10, 15)), 0);
    expect(log.longestStreak, 2);
  });

  test('quizzes feed the average and the best score', () {
    StudyLog quiz(StudyLog log, int percent) => log.quiz(
      materialId: 'm',
      percent: percent,
      at: monday,
      spent: Duration.zero,
    );
    final log = quiz(quiz(const StudyLog(), 100), 50);
    expect(log.averageQuizPercent, 75);
    expect(log.bestQuizPercent, 100);
  });

  test('forget drops the cards but keeps earned time', () {
    final log = review(const StudyLog(), monday).forget('m');
    expect(log.reviewedIn('m'), 0);
    expect(log.lastMaterialId, isNull);
    expect(log.minutesOn(monday), 1);
  });

  test('survives a JSON round trip', () {
    expect(StudyLog.fromJson(sampleLog().toJson()), sampleLog());
  });
}
