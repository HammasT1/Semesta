import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_settings.freezed.dart';

/// Which database file the app reads and writes.
enum DataMode {
  demo('taxila_demo'),
  personal('taxila_personal');

  DataMode(this.fileName);

  final String fileName;
}

enum ThemePreference { system, light, dark }

/// Device-level settings, kept outside the database so they are available
/// before any database is opened.
@freezed
abstract class AppSettings with _$AppSettings {
  const factory AppSettings({
    /// `null` until onboarding is finished.
    DataMode? dataMode,
    @Default(ThemePreference.system) ThemePreference theme,

    /// Off until the student turns it on (and grants permission).
    @Default(false) bool classReminders,

    /// Minutes before each class to remind; one of [reminderLeadOptions].
    @Default(10) int classReminderLeadMinutes,

    /// Master switch for deadline reminders. Each deadline also has its
    /// own lead time (or none). Permission is asked the first time a
    /// deadline with a reminder is saved.
    @Default(true) bool deadlineReminders,
  }) = _AppSettings;

  const AppSettings._();

  static const List<int> reminderLeadOptions = [5, 10, 15, 30];

  bool get isOnboarded => dataMode != null;
}
