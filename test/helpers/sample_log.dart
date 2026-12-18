import 'package:zing/features/progress/domain/study_log.dart';

/// A Sunday evening, so the whole week of [sampleLog] is in the past.
final sampleNow = DateTime(2026, 10, 18, 20);

/// 12h 40m of study, a 7 day current streak and a 21 day longest streak.
StudyLog sampleLog() {
  const week = [35, 50, 20, 60, 45, 90, 30]; // Oct 12-18, 330 minutes
  return StudyLog(
    secondsByDay: {
      for (var i = 0; i < week.length; i++) '2026-10-${12 + i}': week[i] * 60,
      // Sep 1-21: the remaining 430 minutes.
      for (var d = 1; d <= 21; d++)
        '2026-09-${'$d'.padLeft(2, '0')}': (d == 21 ? 30 : 20) * 60,
    },
    cardDue: {
      'cell-biology/f1': sampleNow,
      'cell-biology/f2': sampleNow,
      'cell-biology/f3': sampleNow,
    },
    cardsReviewed: 120,
    quizCount: 2,
    quizPercentSum: 164,
    bestQuizPercent: 94,
    lastMaterialId: 'cell-biology',
  );
}
