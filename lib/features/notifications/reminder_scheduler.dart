import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_plan.dart';

/// Delivers [Reminder]s through the operating system. Faked in tests.
abstract interface class ReminderScheduler {
  /// Replaces everything pending with [reminders].
  Future<void> replaceAll(List<Reminder> reminders);
}

class NoReminders implements ReminderScheduler {
  const NoReminders();

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {}
}

/// Local notifications on Android and iOS; does nothing elsewhere.
class LocalReminderScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;
  Future<void> _last = Future.value();
  bool _asked = false;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _init() async {
    tz_data.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  Future<void> _requestPermission() async {
    if (_asked) return;
    _asked = true;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// Calls are queued so a cancel never lands in the middle of a reschedule.
  @override
  Future<void> replaceAll(List<Reminder> reminders) =>
      _last = _last.then((_) => _replace(reminders));

  Future<void> _replace(List<Reminder> reminders) async {
    if (!_supported) return;
    try {
      await (_ready ??= _init());
      await _plugin.cancelAll();
      if (reminders.isEmpty) return;
      await _requestPermission();
      for (final r in reminders) {
        await _plugin.zonedSchedule(
          id: r.id,
          title: r.title,
          body: r.body,
          scheduledDate: tz.TZDateTime.from(r.at, tz.local),
          // Inexact needs no exact-alarm permission.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'study_reminders',
              'Study reminders',
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
      }
    } catch (e, s) {
      // A missing reminder must never take the app down.
      FlutterError.reportError(
        FlutterErrorDetails(exception: e, stack: s, library: 'reminders'),
      );
    }
  }
}
