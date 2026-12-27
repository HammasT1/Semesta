import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

part 'schedule.freezed.dart';

/// One dated occurrence of a weekly slot.
@freezed
abstract class ClassOccurrence with _$ClassOccurrence {
  const factory ClassOccurrence({
    required TimetableSlot slot,
    required DateTime start,
    required DateTime end,
  }) = _ClassOccurrence;

  const ClassOccurrence._();

  bool isOngoingAt(DateTime now) => !now.isBefore(start) && now.isBefore(end);
}

/// Timetable arithmetic. Times are wall-clock local time; Pakistan has no
/// daylight saving, so a day is always 24 hours.
abstract final class Schedule {
  /// How far ahead [next] looks.
  static const int lookaheadDays = 7;

  /// Classes on [day]'s weekday, earliest first, dated to [day].
  static List<ClassOccurrence> on(DateTime day, Iterable<TimetableSlot> slots) {
    final date = DateTime(day.year, day.month, day.day);
    return [
      for (final slot in slots)
        if (slot.weekday == date.weekday)
          ClassOccurrence(
            slot: slot,
            start: _at(date, slot.startMinute),
            end: _at(date, slot.endMinute),
          ),
    ]..sort((a, b) {
      final byStart = a.start.compareTo(b.start);
      return byStart != 0 ? byStart : a.slot.id.compareTo(b.slot.id);
    });
  }

  /// The class in progress at [now], or else the next one to start within
  /// [lookaheadDays]. `null` if the timetable is empty.
  static ClassOccurrence? next(Iterable<TimetableSlot> slots, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    for (var d = 0; d <= lookaheadDays; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      for (final occurrence in on(day, slots)) {
        if (now.isBefore(occurrence.end)) return occurrence;
      }
    }
    return null;
  }

  /// Today's classes that are in progress or still to come at [now].
  static List<ClassOccurrence> remainingToday(
    Iterable<TimetableSlot> slots,
    DateTime now,
  ) => [
    for (final o in on(now, slots))
      if (now.isBefore(o.end)) o,
  ];

  /// For each slot that overlaps another, the ids of the slots it clashes
  /// with. Slots that touch end-to-start do not clash.
  static Map<int, List<int>> clashes(List<TimetableSlot> slots) {
    final result = <int, List<int>>{};
    for (var i = 0; i < slots.length; i++) {
      for (var j = i + 1; j < slots.length; j++) {
        final a = slots[i];
        final b = slots[j];
        if (a.overlaps(b)) {
          result.putIfAbsent(a.id, () => []).add(b.id);
          result.putIfAbsent(b.id, () => []).add(a.id);
        }
      }
    }
    return result;
  }

  /// Existing slots that [candidate] would overlap, skipping [ignoreId]
  /// (the slot being edited).
  static List<TimetableSlot> clashesWith(
    TimetableSlot candidate,
    Iterable<TimetableSlot> existing, {
    int? ignoreId,
  }) => [
    for (final s in existing)
      if (s.id != ignoreId && s.overlaps(candidate)) s,
  ];

  static DateTime _at(DateTime date, int minute) =>
      DateTime(date.year, date.month, date.day, minute ~/ 60, minute % 60);
}
