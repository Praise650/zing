import 'package:flutter_test/flutter_test.dart';
import 'package:zing/features/notifications/reminder_plan.dart';
import 'package:zing/features/progress/domain/study_log.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  final morning = DateTime(2026, 10, 15, 9);
  const studiedYesterday = StudyLog(secondsByDay: {'2026-10-14': 60});
  const studiedToday = StudyLog(secondsByDay: {'2026-10-15': 60});

  List<Reminder> plan({
    StudyLog log = const StudyLog(),
    DateTime? now,
    bool daily = true,
    bool streak = true,
  }) => planReminders(
    now: now ?? morning,
    daily: daily,
    streakWarnings: streak,
    log: log,
  );

  test('nothing when both switches are off', () {
    expect(plan(daily: false, streak: false), isEmpty);
  });

  test('a daily reminder at 18:00 for the next week', () {
    final r = plan();
    expect(r, hasLength(7));
    expect(r.first.at, DateTime(2026, 10, 15, 18));
    expect(r.last.at, DateTime(2026, 10, 21, 18));
  });

  test('skips today once studied or once the hour has passed', () {
    final tomorrow = DateTime(2026, 10, 16, 18);
    expect(plan(log: studiedToday, streak: false).first.at, tomorrow);
    expect(plan(now: DateTime(2026, 10, 15, 19)).first.at, tomorrow);
  });

  test('warns on the day the streak would break', () {
    final today = plan(log: studiedYesterday, daily: false).single;
    expect(today.at, DateTime(2026, 10, 15, 21));
    final next = plan(log: studiedToday, daily: false).single;
    expect(next.at, DateTime(2026, 10, 16, 21));
  });

  testWidgets('a signed-out app schedules nothing', (tester) async {
    final reminders = RecordingReminders();
    await pumpZing(tester, reminders: reminders);

    expect(reminders.pending, isEmpty);
  });

  testWidgets('a signed-in app schedules reminders', (tester) async {
    final reminders = RecordingReminders();
    await pumpZing(tester, signedInAs: 'Alex', reminders: reminders);

    expect(reminders.pending, isNotEmpty);
  });
}
