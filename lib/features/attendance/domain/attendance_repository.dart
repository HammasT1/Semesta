import 'package:taxila_one/features/attendance/domain/attendance.dart';

abstract interface class AttendanceRepository {
  /// Tally per course id. Courses with no records are absent from the map.
  Stream<Map<int, AttendanceTally>> watchTallies();

  /// Records for one course, newest first.
  Stream<List<AttendanceRecord>> watchForCourse(int courseId);

  /// Records a class and returns the new record's id.
  Future<int> mark({
    required int courseId,
    required DateTime date,
    required AttendanceStatus status,
    int? slotId,
  });

  Future<void> changeStatus(int recordId, AttendanceStatus status);
  Future<void> delete(int recordId);
}
