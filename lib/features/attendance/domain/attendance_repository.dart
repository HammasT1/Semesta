import 'package:taxila_one/features/attendance/domain/attendance.dart';

abstract interface class AttendanceRepository {
  /// Tally per course id. Courses with no records are absent from the map.
  Stream<Map<int, AttendanceTally>> watchTallies();

  /// Records for one course, newest first.
  Stream<List<AttendanceRecord>> watchForCourse(int courseId);

  /// Records of every course on [date]'s calendar day.
  Stream<List<AttendanceRecord>> watchOnDate(DateTime date);

  /// Records a class and returns the record's id.
  ///
  /// A timetable slot holds one class a day, so marking a [slotId] that
  /// already has a record on [date] changes that record instead of adding
  /// a second one. Without a slot (extra or make-up classes) every call
  /// adds a record.
  Future<int> mark({
    required int courseId,
    required DateTime date,
    required AttendanceStatus status,
    int? slotId,
  });

  Future<void> changeStatus(int recordId, AttendanceStatus status);
  Future<void> delete(int recordId);
}
