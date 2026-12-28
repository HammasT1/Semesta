import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/deadlines/domain/deadline_agenda.dart';
import 'package:taxila_one/features/deadlines/domain/deadline_reminder_planner.dart';

void main() {
  final now = DateTime(2026, 10, 14, 10, 30);

  Deadline deadline(
    int id,
    DateTime due, {
    int? reminder,
    DateTime? completedAt,
  }) => Deadline(
    id: id,
    kind: DeadlineKind.assignment,
    title: 'D$id',
    dueAt: due,
    priority: DeadlinePriority.normal,
    reminderMinutesBefore: reminder,
    completedAt: completedAt,
  );

  group('agenda', () {
    test('groups open deadlines by when they are due, soonest first', () {
      final agenda = DeadlineAgendaBuilder.build([
        deadline(1, DateTime(2026, 10, 30)),
        deadline(2, DateTime(2026, 10, 14, 9)),
        deadline(3, DateTime(2026, 10, 14, 23, 59)),
        deadline(4, DateTime(2026, 10, 21, 23, 59)),
        deadline(5, DateTime(2026, 10, 15, 8)),
        deadline(6, DateTime(2026, 10, 22)),
      ], now);
      List<int> ids(DeadlineBucket b) => [
        for (final d in agenda.open[b]!) d.id,
      ];
      expect(ids(DeadlineBucket.overdue), [2]);
      expect(ids(DeadlineBucket.today), [3]);
      // Seven days after today still counts as this week.
      expect(ids(DeadlineBucket.thisWeek), [5, 4]);
      expect(ids(DeadlineBucket.later), [6, 1]);
      expect(agenda.done, isEmpty);
    });

    test('leaves out empty buckets and lists done ones, latest first', () {
      final agenda = DeadlineAgendaBuilder.build([
        deadline(1, DateTime(2026, 10, 3), completedAt: DateTime(2026, 10, 2)),
        deadline(2, DateTime(2026, 10, 5), completedAt: DateTime(2026, 10, 9)),
        deadline(3, DateTime(2026, 11, 30)),
      ], now);
      expect(agenda.open.keys, [DeadlineBucket.later]);
      expect([for (final d in agenda.done) d.id], [2, 1]);
    });
  });

  group('reminder plan', () {
    test('one reminder per open deadline whose time is still ahead', () {
      final plans = DeadlineReminderPlanner.plan([
        deadline(1, DateTime(2026, 10, 15, 23, 59), reminder: 1440),
        // Reminder time already passed: skipped, not fired late.
        deadline(2, DateTime(2026, 10, 14, 11), reminder: 60),
        deadline(3, DateTime(2026, 10, 20)),
        deadline(
          4,
          DateTime(2026, 10, 20),
          reminder: 60,
          completedAt: DateTime(2026, 10, 13),
        ),
      ], now);
      expect(plans, hasLength(1));
      expect(plans.single.id, DeadlineReminderPlanner.idBase + 1);
      expect(plans.single.at, DateTime(2026, 10, 14, 23, 59));
    });

    test('ids stay in their own range', () {
      expect(DeadlineReminderPlanner.isDeadlineReminderId(2000001), isTrue);
      expect(DeadlineReminderPlanner.isDeadlineReminderId(1000001), isFalse);
      expect(DeadlineReminderPlanner.isDeadlineReminderId(3000000), isFalse);
    });
  });
}
