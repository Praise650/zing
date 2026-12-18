import 'package:equatable/equatable.dart';

import '../../flashcards/domain/flashcard.dart';

/// How long until a card is due again, matching the labels on the rating bar.
Duration reviewInterval(ConfidenceRating rating) => switch (rating) {
  ConfidenceRating.again => const Duration(minutes: 1),
  ConfidenceRating.hard => const Duration(days: 1),
  ConfidenceRating.good => const Duration(days: 3),
  ConfidenceRating.easy => const Duration(days: 7),
};

String _dayKey(DateTime d) => d.toIso8601String().substring(0, 10);

/// Calendar arithmetic, so daylight saving changes cannot skip a day.
DateTime _shift(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

/// Everything the user has studied. Immutable; the statistics are derived.
class StudyLog extends Equatable {
  const StudyLog({
    this.secondsByDay = const {},
    this.cardDue = const {},
    this.cardsReviewed = 0,
    this.quizCount = 0,
    this.quizPercentSum = 0,
    this.bestQuizPercent = 0,
    this.lastMaterialId,
  });

  /// Study seconds keyed by `yyyy-mm-dd`. A key means the day was active.
  final Map<String, int> secondsByDay;

  /// Next review time keyed by `materialId/cardId`.
  final Map<String, DateTime> cardDue;
  final int cardsReviewed;
  final int quizCount;
  final int quizPercentSum;
  final int bestQuizPercent;
  final String? lastMaterialId;

  int? get averageQuizPercent =>
      quizCount == 0 ? null : (quizPercentSum / quizCount).round();

  int get totalMinutes => secondsByDay.values.fold(0, (a, b) => a + b) ~/ 60;

  int minutesOn(DateTime day) => (secondsByDay[_dayKey(day)] ?? 0) ~/ 60;

  int minutesInMonth(DateTime now) {
    final month = _dayKey(now).substring(0, 7);
    var seconds = 0;
    secondsByDay.forEach((day, s) {
      if (day.startsWith(month)) seconds += s;
    });
    return seconds ~/ 60;
  }

  /// Monday to Sunday of the week containing [now].
  List<int> weekMinutes(DateTime now) => [
    for (var i = 0; i < 7; i++) minutesOn(_shift(now, i + 1 - now.weekday)),
  ];

  /// Consecutive active days ending today, or yesterday if today is still open.
  int currentStreak(DateTime now) {
    var day = secondsByDay.containsKey(_dayKey(now)) ? now : _shift(now, -1);
    var streak = 0;
    while (secondsByDay.containsKey(_dayKey(day))) {
      streak++;
      day = _shift(day, -1);
    }
    return streak;
  }

  int get longestStreak {
    var longest = 0;
    for (final key in secondsByDay.keys) {
      final start = DateTime.parse(key);
      if (secondsByDay.containsKey(_dayKey(_shift(start, -1)))) continue;
      var length = 1;
      while (secondsByDay.containsKey(_dayKey(_shift(start, length)))) {
        length++;
      }
      if (length > longest) longest = length;
    }
    return longest;
  }

  /// Reviewed cards that are due by the end of today.
  int dueToday(DateTime now) {
    final end = _shift(now, 1);
    return cardDue.values.where((d) => d.isBefore(end)).length;
  }

  /// How many distinct cards of a material have been reviewed.
  int reviewedIn(String materialId) =>
      cardDue.keys.where((k) => k.startsWith('$materialId/')).length;

  Map<String, int> _plus(DateTime at, Duration spent) => {
    ...secondsByDay,
    _dayKey(at): (secondsByDay[_dayKey(at)] ?? 0) + spent.inSeconds,
  };

  StudyLog review({
    required String materialId,
    required String cardId,
    required ConfidenceRating rating,
    required DateTime at,
    required Duration spent,
  }) => StudyLog(
    secondsByDay: _plus(at, spent),
    cardDue: {
      ...cardDue,
      '$materialId/$cardId': at.add(reviewInterval(rating)),
    },
    cardsReviewed: cardsReviewed + 1,
    quizCount: quizCount,
    quizPercentSum: quizPercentSum,
    bestQuizPercent: bestQuizPercent,
    lastMaterialId: materialId,
  );

  StudyLog quiz({
    required String materialId,
    required int percent,
    required DateTime at,
    required Duration spent,
  }) => StudyLog(
    secondsByDay: _plus(at, spent),
    cardDue: cardDue,
    cardsReviewed: cardsReviewed,
    quizCount: quizCount + 1,
    quizPercentSum: quizPercentSum + percent,
    bestQuizPercent: percent > bestQuizPercent ? percent : bestQuizPercent,
    lastMaterialId: materialId,
  );

  /// Drops the schedule for a deleted or regenerated material. Time, streaks
  /// and scores already earned are kept.
  StudyLog forget(String materialId) => StudyLog(
    secondsByDay: secondsByDay,
    cardDue: {
      for (final e in cardDue.entries)
        if (!e.key.startsWith('$materialId/')) e.key: e.value,
    },
    cardsReviewed: cardsReviewed,
    quizCount: quizCount,
    quizPercentSum: quizPercentSum,
    bestQuizPercent: bestQuizPercent,
    lastMaterialId: lastMaterialId == materialId ? null : lastMaterialId,
  );

  factory StudyLog.fromJson(Map<String, dynamic> json) => StudyLog(
    secondsByDay: Map<String, int>.from(json['secondsByDay'] as Map? ?? {}),
    cardDue: {
      for (final e in (json['cardDue'] as Map? ?? {}).entries)
        e.key as String: DateTime.parse(e.value as String),
    },
    cardsReviewed: json['cardsReviewed'] as int? ?? 0,
    quizCount: json['quizCount'] as int? ?? 0,
    quizPercentSum: json['quizPercentSum'] as int? ?? 0,
    bestQuizPercent: json['bestQuizPercent'] as int? ?? 0,
    lastMaterialId: json['lastMaterialId'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'secondsByDay': secondsByDay,
    'cardDue': {
      for (final e in cardDue.entries) e.key: e.value.toIso8601String(),
    },
    'cardsReviewed': cardsReviewed,
    'quizCount': quizCount,
    'quizPercentSum': quizPercentSum,
    'bestQuizPercent': bestQuizPercent,
    'lastMaterialId': lastMaterialId,
  };

  @override
  List<Object?> get props => [
    secondsByDay,
    cardDue,
    cardsReviewed,
    quizCount,
    quizPercentSum,
    bestQuizPercent,
    lastMaterialId,
  ];
}
