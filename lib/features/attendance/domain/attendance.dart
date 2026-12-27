import 'package:freezed_annotation/freezed_annotation.dart';

part 'attendance.freezed.dart';
part 'attendance.g.dart';

enum AttendanceStatus { present, absent, cancelled }

@freezed
abstract class AttendanceRecord with _$AttendanceRecord {
  const factory AttendanceRecord({
    required int id,
    required int courseId,

    /// Calendar date of the class (time part is ignored).
    required DateTime date,
    required AttendanceStatus status,

    /// Timetable slot the class belonged to, if it was marked from one.
    int? slotId,
  }) = _AttendanceRecord;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) =>
      _$AttendanceRecordFromJson(json);
}

/// Counts for one course. Cancelled classes are tracked but never counted
/// as held.
@freezed
abstract class AttendanceTally with _$AttendanceTally {
  const factory AttendanceTally({
    @Default(0) int attended,
    @Default(0) int held,
    @Default(0) int cancelled,
  }) = _AttendanceTally;

  const AttendanceTally._();

  factory AttendanceTally.fromRecords(Iterable<AttendanceRecord> records) {
    var attended = 0;
    var held = 0;
    var cancelled = 0;
    for (final r in records) {
      switch (r.status) {
        case AttendanceStatus.present:
          attended++;
          held++;
        case AttendanceStatus.absent:
          held++;
        case AttendanceStatus.cancelled:
          cancelled++;
      }
    }
    return AttendanceTally(
      attended: attended,
      held: held,
      cancelled: cancelled,
    );
  }

  int get missed => held - attended;

  /// Attendance percentage, or `null` before any class has been held.
  double? get percent => held == 0 ? null : attended * 100 / held;

  AttendanceTally plus({int present = 0, int absent = 0}) =>
      copyWith(attended: attended + present, held: held + present + absent);
}
