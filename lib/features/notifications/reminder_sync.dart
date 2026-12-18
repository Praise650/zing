import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../authentication/presentation/session_cubit.dart';
import '../progress/domain/study_log.dart';
import '../progress/presentation/progress_cubit.dart';
import '../settings/presentation/settings_cubit.dart';
import 'reminder_plan.dart';
import 'reminder_scheduler.dart';

/// Reschedules reminders when sign-in, settings or study history change.
class ReminderSync extends StatefulWidget {
  const ReminderSync({super.key, required this.scheduler, required this.child});

  final ReminderScheduler scheduler;
  final Widget child;

  @override
  State<ReminderSync> createState() => _ReminderSyncState();
}

class _ReminderSyncState extends State<ReminderSync> {
  @override
  void initState() {
    super.initState();
    _sync();
  }

  void _sync() {
    final settings = context.read<SettingsCubit>().state;
    final progress = context.read<ProgressCubit>();
    widget.scheduler.replaceAll(
      context.read<SessionCubit>().state.signedIn
          ? planReminders(
              now: progress.now(),
              daily: settings.dailyReminder,
              streakWarnings: settings.streakWarnings,
              log: progress.state,
            )
          : const [],
    );
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<SessionCubit, SessionState>(
        listenWhen: (a, b) => a.signedIn != b.signedIn,
        listener: (_, _) => _sync(),
      ),
      BlocListener<SettingsCubit, SettingsState>(
        listenWhen: (a, b) =>
            a.dailyReminder != b.dailyReminder ||
            a.streakWarnings != b.streakWarnings,
        listener: (_, _) => _sync(),
      ),
      BlocListener<ProgressCubit, StudyLog>(listener: (_, _) => _sync()),
    ],
    child: widget.child,
  );
}
