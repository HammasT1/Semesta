import 'package:taxila_one/features/deadlines/domain/deadline.dart';

typedef DeadlineReminderPlan = ({int id, Deadline deadline, DateTime at});

abstract final class DeadlineReminderPlanner {
  /// Deadline reminder ids are `idBase + deadlineId`, a range of their
  /// own next to class reminders.
  static const int idBase = 2000000;
  static const int idRange = 1000000;

  /// Lead times a student can pick, in minutes: 1 h, 3 h, 12 h, 1 day,
  /// 2 days, 1 week.
  static const List<int> leadOptions = [60, 180, 720, 1440, 2880, 10080];

  static bool isDeadlineReminderId(int id) =>
      id >= idBase && id < idBase + idRange;

  /// One reminder per open deadline that asks for one, if its time is
  /// still ahead of [now]. Past reminder times are skipped rather than
  /// fired late.
  static List<DeadlineReminderPlan> plan(
    Iterable<Deadline> deadlines,
    DateTime now,
  ) => [
    for (final d in deadlines)
      if (!d.isDone && d.reminderMinutesBefore != null)
        if (d.dueAt.subtract(Duration(minutes: d.reminderMinutesBefore!))
            case final at when at.isAfter(now))
          (id: idBase + d.id, deadline: d, at: at),
  ];
}
