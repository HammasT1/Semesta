import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/timetable/domain/class_reminder_planner.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

TimetableSlot slot(int id, int weekday, int startMinute) => TimetableSlot(
  id: id,
  courseId: 1,
  weekday: weekday,
  startMinute: startMinute,
  endMinute: startMinute + 60,
  room: '',
  kind: SessionKind.theory,
);

void main() {
  test('fires lead minutes before the class, same day', () {
    final plans = ClassReminderPlanner.plan([
      slot(7, DateTime.tuesday, 10 * 60),
    ], leadMinutes: 15);
    expect(plans.single.weekday, DateTime.tuesday);
    expect(plans.single.minuteOfDay, 9 * 60 + 45);
    expect(plans.single.id, ClassReminderPlanner.idBase + 7);
  });

  test('a reminder before an early class moves to the previous day', () {
    final plans = ClassReminderPlanner.plan([
      slot(1, DateTime.tuesday, 5), // 00:05 Tuesday
      slot(2, DateTime.monday, 10), // 00:10 Monday -> Sunday
    ], leadMinutes: 30);
    expect(plans[0].weekday, DateTime.monday);
    expect(plans[0].minuteOfDay, 23 * 60 + 35);
    expect(plans[1].weekday, DateTime.sunday);
    expect(plans[1].minuteOfDay, 23 * 60 + 40);
  });

  test('ids are stable, distinct and recognisable', () {
    final plans = ClassReminderPlanner.plan([
      slot(1, 1, 600),
      slot(2, 1, 700),
    ], leadMinutes: 10);
    expect(plans.map((p) => p.id).toSet(), hasLength(2));
    expect(
      plans.every((p) => ClassReminderPlanner.isClassReminderId(p.id)),
      isTrue,
    );
    expect(ClassReminderPlanner.isClassReminderId(42), isFalse);
  });

  test('rejects a negative lead time', () {
    expect(
      () => ClassReminderPlanner.plan([slot(1, 1, 600)], leadMinutes: -1),
      throwsArgumentError,
    );
  });
}
