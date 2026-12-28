import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/core/notifications/notification_gateway.dart';
import 'package:taxila_one/core/time/weekly.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// [NotificationGateway] backed by flutter_local_notifications.
///
/// Reminders are scheduled in [AppConfig.timeZone] (Asia/Karachi), because
/// class times are campus wall-clock times even if the phone's zone is set
/// to something else.
class LocalNotificationGateway implements NotificationGateway {
  LocalNotificationGateway._(this._plugin, this._zone, this.deviceTimeZone);

  final FlutterLocalNotificationsPlugin _plugin;
  final tz.Location _zone;

  /// The phone's own IANA zone, or `null` if it could not be read.
  final String? deviceTimeZone;

  /// Initializes the plugin. [onTap] receives the payload of a tapped
  /// notification, including the one that launched the app.
  static Future<LocalNotificationGateway> create({
    required void Function(String payload) onTap,
  }) async {
    tz_data.initializeTimeZones();
    final zone = tz.getLocation(AppConfig.timeZone);
    String? deviceZone;
    try {
      deviceZone = (await FlutterTimezone.getLocalTimezone()).identifier;
    } on Exception catch (e, stack) {
      // Only used to tell the student which zone reminders follow.
      developer.log(
        'Could not read device time zone',
        name: 'taxila_one',
        error: e,
        stackTrace: stack,
      );
    }

    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          // Asked only when the student turns reminders on.
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) onTap(payload);
      },
    );
    final launch = await plugin.getNotificationAppLaunchDetails();
    final launchPayload = launch?.notificationResponse?.payload;
    if ((launch?.didNotificationLaunchApp ?? false) && launchPayload != null) {
      // Let the first frame build before navigating.
      scheduleMicrotask(() => onTap(launchPayload));
    }
    return LocalNotificationGateway._(plugin, zone, deviceZone);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> isPermitted() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _android?.areNotificationsEnabled() ?? false;
    }
    final options = await _ios?.checkPermissions();
    return options?.isEnabled ?? false;
  }

  @override
  Future<bool> requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _android?.requestNotificationsPermission() ?? false;
    }
    return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<bool> canScheduleExact() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<void> requestExactPermission() async {
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> scheduleWeekly(
    WeeklyNotification n, {
    required ReminderChannel channel,
    required bool exact,
  }) async {
    final nowHere = tz.TZDateTime.now(_zone);
    final next = nextWeekly(
      DateTime(
        nowHere.year,
        nowHere.month,
        nowHere.day,
        nowHere.hour,
        nowHere.minute,
      ),
      weekday: n.weekday,
      minuteOfDay: n.minuteOfDay,
    );
    await _plugin.zonedSchedule(
      id: n.id,
      title: n.title,
      body: n.body,
      payload: n.payload,
      scheduledDate: tz.TZDateTime(
        _zone,
        next.year,
        next.month,
        next.day,
        next.hour,
        next.minute,
      ),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  @override
  Future<Set<int>> pendingIds() async => {
    for (final r in await _plugin.pendingNotificationRequests()) r.id,
  };

  @override
  Future<void> cancel(Iterable<int> ids) async {
    for (final id in ids) {
      await _plugin.cancel(id: id);
    }
  }
}
