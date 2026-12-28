import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

part 'class_reminder_planner.freezed.dart';

/// When to fire the weekly reminder for one slot.
@freezed
abstract class ClassReminderPlan with _$ClassReminderPlan {
  const factory ClassReminderPlan({
    /// Stable notification id for this slot.
    required int id,
    required TimetableSlot slot,

    /// ISO weekday the reminder fires on (may be the day before the class).
    required int weekday,

    /// Minute of that day the reminder fires at.
    required int minuteOfDay,
  }) = _ClassReminderPlan;
}

/// Turns the weekly timetable into weekly reminders.
abstract final class ClassReminderPlanner {
  /// Class reminder ids are `idBase + slotId`, so they never collide with
  /// other reminder kinds and can be found again to cancel them.
  static const int idBase = 1000000;
  static const int idRange = 1000000;

  static bool isClassReminderId(int id) =>
      id >= idBase && id < idBase + idRange;

  static List<ClassReminderPlan> plan(
    Iterable<TimetableSlot> slots, {
    required int leadMinutes,
  }) {
    if (leadMinutes < 0) throw ArgumentError.value(leadMinutes, 'leadMinutes');
    return [
      for (final slot in slots)
        () {
          var minute = slot.startMinute - leadMinutes;
          var weekday = slot.weekday;
          // A reminder before an early class can fall on the previous day.
          while (minute < 0) {
            minute += 24 * 60;
            weekday = weekday == DateTime.monday
                ? DateTime.sunday
                : weekday - 1;
          }
          return ClassReminderPlan(
            id: idBase + slot.id,
            slot: slot,
            weekday: weekday,
            minuteOfDay: minute,
          );
        }(),
    ];
  }
}
