/// A weekly repeating notification.
class WeeklyNotification {
  const WeeklyNotification({
    required this.id,
    required this.weekday,
    required this.minuteOfDay,
    required this.title,
    required this.body,
    this.payload,
  });

  final int id;

  /// ISO weekday (1 = Monday).
  final int weekday;
  final int minuteOfDay;
  final String title;
  final String body;

  /// Route to open when the notification is tapped.
  final String? payload;
}

/// A notification that fires once.
class OneTimeNotification {
  const OneTimeNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    this.payload,
  });

  final int id;

  /// Wall-clock time in the app's time zone (Asia/Karachi).
  final DateTime at;
  final String title;
  final String body;

  /// Route to open when the notification is tapped.
  final String? payload;
}

/// Text for the Android notification channel, already localized.
class ReminderChannel {
  const ReminderChannel({
    required this.id,
    required this.name,
    required this.description,
  });

  final String id;
  final String name;
  final String description;
}

/// The app's view of the OS notification system. The real implementation
/// wraps flutter_local_notifications; tests use a fake.
abstract interface class NotificationGateway {
  /// Whether the app may show notifications right now.
  Future<bool> isPermitted();

  /// Asks the OS for permission. Returns whether it was granted.
  Future<bool> requestPermission();

  /// Whether reminders can fire at the exact minute (Android 12+ may
  /// require the student to allow this in system settings).
  Future<bool> canScheduleExact();

  /// Opens the system screen where exact alarms can be allowed.
  Future<void> requestExactPermission();

  Future<void> scheduleWeekly(
    WeeklyNotification notification, {
    required ReminderChannel channel,
    required bool exact,
  });

  Future<void> scheduleOnce(
    OneTimeNotification notification, {
    required ReminderChannel channel,
    required bool exact,
  });

  /// Ids of notifications that are scheduled and not yet cancelled.
  Future<Set<int>> pendingIds();

  Future<void> cancel(Iterable<int> ids);
}
