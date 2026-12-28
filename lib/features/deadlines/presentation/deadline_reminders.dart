import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/notifications/notification_gateway.dart';
import 'package:taxila_one/core/notifications/notification_providers.dart';
import 'package:taxila_one/core/notifications/notification_text.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/deadlines/domain/deadline_reminder_planner.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_providers.dart';

part 'deadline_reminders.g.dart';

enum DeadlineReminderStatus {
  /// Switched off in settings (or not onboarded yet).
  off,

  /// No open deadline asks for a reminder that is still ahead.
  none,

  /// Some deadline wants a reminder, but the OS does not allow them.
  blocked,

  /// Scheduled.
  scheduled,
}

typedef DeadlineReminderState = ({DeadlineReminderStatus status, int count});

/// Keeps one-time deadline reminders in step with the deadlines and the
/// settings switch. Re-runs when either changes and when the app comes
/// back to the foreground (see `TaxilaOneApp`), so a moved, finished or
/// deleted deadline never leaves a stale reminder.
@Riverpod(keepAlive: true)
Future<DeadlineReminderState> deadlineReminderSync(Ref ref) async {
  final on = ref.watch(
    appSettingsControllerProvider.select(
      (s) => s.isOnboarded && s.deadlineReminders,
    ),
  );
  // The mode decides which database the deadlines come from.
  ref.watch(dataModeProvider);
  final gateway = ref.watch(notificationGatewayProvider);
  final deadlines = on ? ref.watch(openDeadlinesProvider.future) : null;
  final courses = on ? ref.watch(coursesByIdProvider.future) : null;

  Future<void> cancelStale(Set<int> keep) async {
    final stale = (await gateway.pendingIds()).where(
      (id) =>
          DeadlineReminderPlanner.isDeadlineReminderId(id) &&
          !keep.contains(id),
    );
    await gateway.cancel(stale.toList());
  }

  if (deadlines == null || courses == null) {
    await cancelStale(const {});
    return (status: DeadlineReminderStatus.off, count: 0);
  }
  final plans = DeadlineReminderPlanner.plan(
    await deadlines,
    ref.read(clockProvider)(),
  );
  final coursesById = await courses;
  if (plans.isEmpty) {
    await cancelStale(const {});
    return (status: DeadlineReminderStatus.none, count: 0);
  }
  if (!await gateway.isPermitted()) {
    await cancelStale(const {});
    return (status: DeadlineReminderStatus.blocked, count: 0);
  }
  final exact = await gateway.canScheduleExact();
  if (!ref.mounted) return (status: DeadlineReminderStatus.off, count: 0);

  final l10n = await notificationLocalizations();
  final format = DateFormat.MMMEd(l10n.localeName).add_jm();
  final channel = ReminderChannel(
    id: 'deadline_reminders',
    name: l10n.reminderChannelDeadlines,
    description: l10n.reminderChannelDeadlinesDescription,
  );
  await cancelStale({for (final p in plans) p.id});
  for (final plan in plans) {
    if (!ref.mounted) return (status: DeadlineReminderStatus.off, count: 0);
    final d = plan.deadline;
    final code = coursesById[d.courseId]?.code;
    final due = format.format(d.dueAt);
    await gateway.scheduleOnce(
      OneTimeNotification(
        id: plan.id,
        at: plan.at,
        title: d.title,
        body: code == null
            ? l10n.reminderDeadlineBodyNoCourse(due)
            : l10n.reminderDeadlineBody(code, due),
        payload: Routes.deadlineEdit(d.id),
      ),
      channel: channel,
      exact: exact,
    );
  }
  return (status: DeadlineReminderStatus.scheduled, count: plans.length);
}
