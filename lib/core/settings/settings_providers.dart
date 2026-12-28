import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_store.dart';

part 'settings_providers.g.dart';

/// Must be overridden at startup with an opened store.
@Riverpod(keepAlive: true)
SettingsStore settingsStore(Ref ref) =>
    throw StateError('settingsStoreProvider was not overridden');

@Riverpod(keepAlive: true)
class AppSettingsController extends _$AppSettingsController {
  @override
  AppSettings build() => ref.watch(settingsStoreProvider).read();

  Future<void> setDataMode(DataMode? mode) =>
      _save(state.copyWith(dataMode: mode));

  Future<void> setTheme(ThemePreference theme) =>
      _save(state.copyWith(theme: theme));

  Future<void> setClassReminders({required bool enabled}) =>
      _save(state.copyWith(classReminders: enabled));

  Future<void> setClassReminderLead(int minutes) {
    if (!AppSettings.reminderLeadOptions.contains(minutes)) {
      throw ArgumentError.value(minutes, 'minutes', 'not a lead option');
    }
    return _save(state.copyWith(classReminderLeadMinutes: minutes));
  }

  Future<void> setDeadlineReminders({required bool enabled}) =>
      _save(state.copyWith(deadlineReminders: enabled));

  Future<void> _save(AppSettings next) async {
    await ref.read(settingsStoreProvider).write(next);
    state = next;
  }
}

/// The active data mode; `null` before onboarding.
@Riverpod(keepAlive: true)
DataMode? dataMode(Ref ref) =>
    ref.watch(appSettingsControllerProvider.select((s) => s.dataMode));
