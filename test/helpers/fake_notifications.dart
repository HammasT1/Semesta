import 'package:taxila_one/core/notifications/notification_gateway.dart';

/// In-memory [NotificationGateway] that records what was scheduled.
class FakeNotificationGateway implements NotificationGateway {
  FakeNotificationGateway({
    this.permitted = false,
    this.grantOnRequest = true,
    this.exact = true,
  });

  bool permitted;

  /// What the "OS dialog" answers when permission is requested.
  bool grantOnRequest;
  bool exact;
  int permissionRequests = 0;
  int exactRequests = 0;
  final Map<int, WeeklyNotification> scheduled = {};
  final Map<int, OneTimeNotification> scheduledOnce = {};

  @override
  Future<bool> isPermitted() async => permitted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permitted = permitted || grantOnRequest;
  }

  @override
  Future<bool> canScheduleExact() async => exact;

  @override
  Future<void> requestExactPermission() async => exactRequests++;

  @override
  Future<void> scheduleWeekly(
    WeeklyNotification notification, {
    required ReminderChannel channel,
    required bool exact,
  }) async => scheduled[notification.id] = notification;

  @override
  Future<void> scheduleOnce(
    OneTimeNotification notification, {
    required ReminderChannel channel,
    required bool exact,
  }) async => scheduledOnce[notification.id] = notification;

  @override
  Future<Set<int>> pendingIds() async => {
    ...scheduled.keys,
    ...scheduledOnce.keys,
  };

  @override
  Future<void> cancel(Iterable<int> ids) async {
    for (final id in ids) {
      scheduled.remove(id);
      scheduledOnce.remove(id);
    }
  }
}
