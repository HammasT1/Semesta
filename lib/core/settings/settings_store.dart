import 'package:shared_preferences/shared_preferences.dart';
import 'package:taxila_one/core/settings/app_settings.dart';

/// Persists [AppSettings]. Reads are synchronous so the router can decide
/// the first screen without a loading flash.
abstract interface class SettingsStore {
  AppSettings read();
  Future<void> write(AppSettings settings);
}

class SharedPrefsSettingsStore implements SettingsStore {
  SharedPrefsSettingsStore(this._prefs);

  static const _modeKey = 'data_mode';
  static const _themeKey = 'theme';
  static const _classRemindersKey = 'class_reminders';
  static const _classLeadKey = 'class_reminder_lead_minutes';
  static const _deadlineRemindersKey = 'deadline_reminders';
  static const Set<String> allowedKeys = {
    _modeKey,
    _themeKey,
    _classRemindersKey,
    _classLeadKey,
    _deadlineRemindersKey,
  };

  final SharedPreferencesWithCache _prefs;

  static Future<SharedPrefsSettingsStore> open() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: allowedKeys,
      ),
    );
    return SharedPrefsSettingsStore(prefs);
  }

  @override
  AppSettings read() => AppSettings(
    dataMode: _byName(DataMode.values, _prefs.getString(_modeKey)),
    theme:
        _byName(ThemePreference.values, _prefs.getString(_themeKey)) ??
        ThemePreference.system,
    classReminders: _prefs.getBool(_classRemindersKey) ?? false,
    classReminderLeadMinutes: _lead(_prefs.getInt(_classLeadKey)),
    deadlineReminders: _prefs.getBool(_deadlineRemindersKey) ?? true,
  );

  /// Unknown or missing values fall back to the default lead time.
  static int _lead(int? stored) =>
      AppSettings.reminderLeadOptions.contains(stored)
      ? stored!
      : const AppSettings().classReminderLeadMinutes;

  @override
  Future<void> write(AppSettings settings) async {
    final mode = settings.dataMode;
    if (mode == null) {
      await _prefs.remove(_modeKey);
    } else {
      await _prefs.setString(_modeKey, mode.name);
    }
    await _prefs.setString(_themeKey, settings.theme.name);
    await _prefs.setBool(_classRemindersKey, settings.classReminders);
    await _prefs.setInt(_classLeadKey, settings.classReminderLeadMinutes);
    await _prefs.setBool(_deadlineRemindersKey, settings.deadlineReminders);
  }

  static T? _byName<T extends Enum>(List<T> values, String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }
}

/// For tests and previews.
class InMemorySettingsStore implements SettingsStore {
  InMemorySettingsStore([this._settings = const AppSettings()]);

  AppSettings _settings;

  @override
  AppSettings read() => _settings;

  @override
  Future<void> write(AppSettings settings) async => _settings = settings;
}
