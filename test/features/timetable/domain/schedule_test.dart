import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/timetable/domain/schedule.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

TimetableSlot slot(
  int id,
  int weekday,
  int startHour,
  int startMinute,
  int lengthMinutes,
) => TimetableSlot(
  id: id,
  courseId: id,
  weekday: weekday,
  startMinute: startHour * 60 + startMinute,
  endMinute: startHour * 60 + startMinute + lengthMinutes,
  room: 'R$id',
  kind: SessionKind.theory,
);

void main() {
  // 2026-10-14 is a Wednesday.
  final slots = [
    slot(1, DateTime.monday, 8, 30, 80),
    slot(2, DateTime.wednesday, 8, 30, 80),
    slot(3, DateTime.wednesday, 10, 0, 80),
    slot(4, DateTime.wednesday, 14, 0, 180),
    slot(5, DateTime.friday, 11, 30, 80),
  ];

  group('on', () {
    test("dates the day's slots and sorts them by start", () {
      final day = Schedule.on(DateTime(2026, 10, 14, 23), slots.reversed);
      expect(day.map((o) => o.slot.id), [2, 3, 4]);
      expect(day.first.start, DateTime(2026, 10, 14, 8, 30));
      expect(day.first.end, DateTime(2026, 10, 14, 9, 50));
    });

    test('is empty on a day without classes', () {
      expect(Schedule.on(DateTime(2026, 10, 17), slots), isEmpty);
    });
  });

  group('next', () {
    test('a class in progress is "next"', () {
      final next = Schedule.next(slots, DateTime(2026, 10, 14, 9));
      expect(next?.slot.id, 2);
      expect(next!.isOngoingAt(DateTime(2026, 10, 14, 9)), isTrue);
    });

    test('at the exact end time, moves on to the following class', () {
      final next = Schedule.next(slots, DateTime(2026, 10, 14, 9, 50));
      expect(next?.slot.id, 3);
      expect(next!.isOngoingAt(DateTime(2026, 10, 14, 9, 50)), isFalse);
    });

    test('after the last class today, finds the next day with classes', () {
      final next = Schedule.next(slots, DateTime(2026, 10, 14, 18));
      expect(next?.slot.id, 5);
      expect(next?.start, DateTime(2026, 10, 16, 11, 30));
    });

    test('wraps over the weekend to Monday', () {
      final next = Schedule.next(slots, DateTime(2026, 10, 17, 12));
      expect(next?.slot.id, 1);
      expect(next?.start, DateTime(2026, 10, 19, 8, 30));
    });

    test('the same weekday next week counts', () {
      final only = [slot(9, DateTime.wednesday, 8, 0, 60)];
      final next = Schedule.next(only, DateTime(2026, 10, 14, 12));
      expect(next?.start, DateTime(2026, 10, 21, 8));
    });

    test('null for an empty timetable', () {
      expect(Schedule.next(const [], DateTime(2026, 10, 14)), isNull);
    });

    test('works across month and year ends', () {
      final only = [slot(9, DateTime.friday, 9, 0, 60)];
      // Thu 31 Dec 2026 -> Fri 1 Jan 2027.
      final next = Schedule.next(only, DateTime(2026, 12, 31, 20));
      expect(next?.start, DateTime(2027, 1, 1, 9));
    });
  });

  test('remainingToday keeps in-progress and later classes', () {
    final remaining = Schedule.remainingToday(
      slots,
      DateTime(2026, 10, 14, 10, 30),
    );
    expect(remaining.map((o) => o.slot.id), [3, 4]);
  });

  group('clashes', () {
    test('overlaps clash in both directions; touching slots do not', () {
      final list = [
        slot(1, DateTime.monday, 8, 0, 60),
        slot(2, DateTime.monday, 8, 30, 60), // overlaps 1
        slot(3, DateTime.monday, 9, 30, 30), // touches 2's end
        slot(4, DateTime.tuesday, 8, 0, 60), // other day
      ];
      final clashes = Schedule.clashes(list);
      expect(clashes, {
        1: [2],
        2: [1],
      });
    });

    test('a slot inside another clashes', () {
      final list = [
        slot(1, DateTime.monday, 14, 0, 180),
        slot(2, DateTime.monday, 15, 0, 30),
      ];
      expect(Schedule.clashes(list).keys, containsAll([1, 2]));
    });

    test('clashesWith ignores the slot being edited', () {
      final existing = [slot(1, DateTime.monday, 8, 0, 60)];
      final moved = slot(1, DateTime.monday, 8, 30, 60);
      expect(Schedule.clashesWith(moved, existing, ignoreId: 1), isEmpty);
      expect(
        Schedule.clashesWith(moved.copyWith(id: 0), existing),
        hasLength(1),
      );
    });
  });
}
