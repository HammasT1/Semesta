import 'package:freezed_annotation/freezed_annotation.dart';

part 'timetable_slot.freezed.dart';
part 'timetable_slot.g.dart';

enum SessionKind { theory, lab }

/// A weekly recurring class.
@freezed
abstract class TimetableSlot with _$TimetableSlot {
  const factory TimetableSlot({
    required int id,
    required int courseId,

    /// ISO weekday: [DateTime.monday] (1) to [DateTime.sunday] (7).
    required int weekday,

    /// Minutes after midnight, local time.
    required int startMinute,
    required int endMinute,
    required String room,
    required SessionKind kind,
  }) = _TimetableSlot;

  const TimetableSlot._();

  factory TimetableSlot.fromJson(Map<String, dynamic> json) =>
      _$TimetableSlotFromJson(json);

  int get durationMinutes => endMinute - startMinute;

  /// True when both slots are on the same day and their times overlap.
  bool overlaps(TimetableSlot other) =>
      weekday == other.weekday &&
      startMinute < other.endMinute &&
      other.startMinute < endMinute;
}
