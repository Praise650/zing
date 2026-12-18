import '../progress/domain/study_log.dart';

class Reminder {
  const Reminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;
}

/// The notifications that should be pending right now. Recomputed whenever
/// settings or study history change.
List<Reminder> planReminders({
  required DateTime now,
  required bool daily,
  required bool streakWarnings,
  required StudyLog log,
  int days = 7,
}) {
  DateTime at(int offset, int hour) =>
      DateTime(now.year, now.month, now.day + offset, hour);
  final studiedToday = log.secondsByDay.containsKey(
    now.toIso8601String().substring(0, 10),
  );
  final streak = log.currentStreak(now);
  return [
    if (daily)
      for (var i = 0; i < days; i++)
        if ((i > 0 || !studiedToday) && at(i, 18).isAfter(now))
          Reminder(
            id: i,
            at: at(i, 18),
            title: 'Time to study',
            body: 'A few cards now keeps them fresh.',
          ),
    // Only the next day on which the streak would actually break.
    if (streakWarnings &&
        streak > 0 &&
        at(studiedToday ? 1 : 0, 21).isAfter(now))
      Reminder(
        id: 100,
        at: at(studiedToday ? 1 : 0, 21),
        title: 'Your streak is at risk',
        body: streak == 1
            ? 'Study today to keep your 1 day streak.'
            : 'Study today to keep your $streak day streak.',
      ),
  ];
}
