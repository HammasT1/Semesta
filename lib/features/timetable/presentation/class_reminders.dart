import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/notifications/notification_gateway.dart';
import 'package:taxila_one/core/notifications/notification_providers.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/features/timetable/domain/class_reminder_planner.dart';
import 'package:taxila_one/features/timetable/presentation/timetable_providers.dart';
import 'package:taxila_one/l10n/l10n.dart';

part 'class_reminders.g.dart';

enum ClassReminderStatus {
  /// Turned off by the student (or not onboarded yet).
  off,

  /// Turned on, but the OS does not allow notifications.
  blocked,

  /// Scheduled.
  scheduled,
}

typedef ClassReminderState = ({
  ClassReminderStatus status,

  /// Number of weekly reminders scheduled.
  int count,

  /// Whether they fire at the exact minute (otherwise Android may delay
  /// them by a few minutes).
  bool exact,
});

/// Keeps the OS's scheduled class reminders in step with the timetable
/// and settings. Re-runs whenever either changes, and on every launch, so
/// a changed or deleted class never leaves a stale reminder behind.
@Riverpod(keepAlive: true)
Future<ClassReminderState> classReminderSync(Ref ref) async {
  final settings = ref.watch(
    appSettingsControllerProvider.select(
      (s) => (
        on: s.isOnboarded && s.classReminders,
        lead: s.classReminderLeadMinutes,
        mode: s.dataMode,
      ),
    ),
  );
  final gateway = ref.watch(notificationGatewayProvider);
  // Watch before any await so the dependency is always registered.
  final timetable = settings.on
      ? ref.watch(timetableDataProvider.future)
      : null;

  Future<void> cancelStale(Set<int> keep) async {
    final stale = (await gateway.pendingIds()).where(
      (id) => ClassReminderPlanner.isClassReminderId(id) && !keep.contains(id),
    );
    await gateway.cancel(stale.toList());
  }

  const none = (status: ClassReminderStatus.off, count: 0, exact: false);
  if (timetable == null) {
    await cancelStale(const {});
    return none;
  }
  if (!await gateway.isPermitted()) {
    await cancelStale(const {});
    return (status: ClassReminderStatus.blocked, count: 0, exact: false);
  }

  final data = await timetable;
  final exact = await gateway.canScheduleExact();
  if (!ref.mounted) return none;

  final l10n = _notificationLocalizations();
  // The sync can run before Flutter's localization delegates have loaded
  // date symbols, so load them here (idempotent and cheap).
  await initializeDateFormatting(l10n.localeName);
  final timeFormat = DateFormat.jm(l10n.localeName);
  final plans = ClassReminderPlanner.plan(
    data.slots,
    leadMinutes: settings.lead,
  );
  await cancelStale({for (final p in plans) p.id});
  final channel = ReminderChannel(
    id: 'class_reminders',
    name: l10n.reminderChannelClasses,
    description: l10n.reminderChannelClassesDescription,
  );
  var count = 0;
  for (final plan in plans) {
    if (!ref.mounted) return none;
    final course = data.courses[plan.slot.courseId];
    if (course == null) continue;
    final start = DateTime(2024, 1, 1, 0, plan.slot.startMinute);
    final time = timeFormat.format(start);
    await gateway.scheduleWeekly(
      WeeklyNotification(
        id: plan.id,
        weekday: plan.weekday,
        minuteOfDay: plan.minuteOfDay,
        title: l10n.reminderClassTitle(course.code, settings.lead),
        body: plan.slot.room.isEmpty
            ? l10n.reminderClassBodyNoRoom(course.title, time)
            : l10n.reminderClassBody(course.title, time, plan.slot.room),
        payload: Routes.timetable,
      ),
      channel: channel,
      exact: exact,
    );
    count++;
  }
  return (status: ClassReminderStatus.scheduled, count: count, exact: exact);
}

/// Notifications are built without a BuildContext, so use the device
/// locale if the app supports it, else English.
AppLocalizations _notificationLocalizations() {
  final device = PlatformDispatcher.instance.locale;
  final supported = AppLocalizations.supportedLocales.any(
    (l) => l.languageCode == device.languageCode,
  );
  return lookupAppLocalizations(supported ? device : const Locale('en'));
}
