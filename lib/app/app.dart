import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/data/mock_data.dart';
import '../features/authentication/presentation/session_cubit.dart';
import '../features/materials/data/material_file_store.dart';
import '../features/materials/data/material_picker.dart';
import '../features/materials/data/mock_study_generator.dart';
import '../features/notifications/reminder_scheduler.dart';
import '../features/notifications/reminder_sync.dart';
import '../features/materials/domain/study_generator.dart';
import '../features/materials/presentation/materials_cubit.dart';
import '../features/progress/presentation/progress_cubit.dart';
import '../features/profile/presentation/theme_cubit.dart';
import '../features/settings/presentation/settings_cubit.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class ZingApp extends StatefulWidget {
  const ZingApp({
    super.key,
    this.router,
    this.generator = const MockStudyGenerator(),
    this.now,
    this.picker = const DeviceMaterialPicker(),
    this.files = const MaterialFileStore(),
    this.reminders = const NoReminders(),
  });

  final MaterialPicker picker;

  /// Where imported files are kept; deleted with their material.
  final MaterialFileStore files;

  /// `main` passes the real scheduler; the default keeps tests silent.
  final ReminderScheduler reminders;

  /// Fixes the clock used for study history in tests.
  final DateTime Function()? now;

  /// The AI integration. Swap the mock for a real implementation here.
  final StudyGenerator generator;

  /// Override in tests to start on a specific route. An injected router is
  /// responsible for its own auth redirects.
  final GoRouter? router;

  @override
  State<ZingApp> createState() => _ZingAppState();
}

class _ZingAppState extends State<ZingApp> {
  // Created here (not in build) because the router listens to the session.
  final _session = SessionCubit();
  late final GoRouter _router =
      widget.router ?? createRouter(session: _session);

  @override
  void dispose() {
    _session.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: widget.generator),
        RepositoryProvider.value(value: widget.picker),
        RepositoryProvider.value(value: widget.files),
      ],
      child: _providers(),
    );
  }

  Widget _providers() {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ProgressCubit(now: widget.now)),
        BlocProvider.value(value: _session),
        BlocProvider(create: (_) => ThemeCubit()),
        BlocProvider(create: (_) => SettingsCubit()),
        BlocProvider(create: (_) => MaterialsCubit(seed: MockData.materials)),
      ],
      child: ReminderSync(
        scheduler: widget.reminders,
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, mode) => MaterialApp.router(
            title: 'Zing',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}
