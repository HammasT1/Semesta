import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/app/router.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/motion.dart';
import 'package:taxila_one/features/timetable/presentation/class_reminders.dart';
import 'package:taxila_one/l10n/l10n.dart';

class TaxilaOneApp extends ConsumerStatefulWidget {
  const TaxilaOneApp({super.key});

  @override
  ConsumerState<TaxilaOneApp> createState() => _TaxilaOneAppState();
}

class _TaxilaOneAppState extends ConsumerState<TaxilaOneApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Coming back from system settings may have changed notification
    // permission, so bring reminders back in step.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(classReminderSyncProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps reminders in sync for the life of the app, and reports any
    // failure instead of dropping it.
    ref.listen(classReminderSyncProvider, (_, next) {
      if (next case AsyncError(:final error, :final stackTrace)) {
        developer.log(
          'Class reminder sync failed',
          name: 'taxila_one',
          error: error,
          stackTrace: stackTrace,
        );
      }
    });
    final theme = ref.watch(
      appSettingsControllerProvider.select((s) => s.theme),
    );
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: switch (theme) {
        ThemePreference.system => ThemeMode.system,
        ThemePreference.light => ThemeMode.light,
        ThemePreference.dark => ThemeMode.dark,
      },
      themeAnimationDuration: Motion.of(context, Motion.medium),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
