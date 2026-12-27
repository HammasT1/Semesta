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
  }) = _AppSettings;

  const AppSettings._();

  bool get isOnboarded => dataMode != null;
}
