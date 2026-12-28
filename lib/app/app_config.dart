import 'package:flutter/painting.dart';

/// Single place for the app's identity. Change the name, logo and brand
/// colors here; the theme and every screen read from this file.
abstract final class AppConfig {
  static const String appName = 'Taxila One';

  /// Short form used inside the placeholder logo.
  static const String monogram = 'T1';

  /// Start of backup file names, e.g. `taxila-one-backup-2026-10-14.json`.
  static const String backupFilePrefix = 'taxila-one-backup';

  /// Path of a logo image under `assets/`, or `null` to draw the monogram
  /// placeholder. When you add the logo, register it under `flutter/assets`
  /// in pubspec.yaml and set the path here.
  static const String? logoAssetPath = null;

  /// Brand colors used by `AppPalette`. The dark-theme variants must be
  /// light enough for text on the dark surface (contrast >= 4.5:1); the
  /// contrast test in `test/core/theme` fails if they are not.
  static const Color brandPrimary = Color(0xFF0F4C5C); // ink teal
  static const Color brandPrimaryDark = Color(0xFF8CCFDD);
  static const Color brandAccent = Color(0xFF8A6A1F); // brass
  static const Color brandAccentDark = Color(0xFFE3C27A);

  /// Suggestions for the department field. Students can type any name,
  /// so an incomplete or outdated list never blocks anyone.
  static const List<String> departmentSuggestions = [
    'Civil Engineering',
    'Computer Engineering',
    'Computer Science',
    'Electrical Engineering',
    'Electronics Engineering',
    'Energy Engineering',
    'Environmental Engineering',
    'Industrial Engineering',
    'Mechanical Engineering',
    'Mechatronics Engineering',
    'Software Engineering',
    'Telecommunication Engineering',
  ];

  /// IANA time zone used for scheduling reminders.
  static const String timeZone = 'Asia/Karachi';
}
