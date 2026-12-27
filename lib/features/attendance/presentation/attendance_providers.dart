import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/features/attendance/data/drift_attendance_repository.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/attendance/domain/attendance_calculator.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';

part 'attendance_providers.g.dart';

typedef CourseAttendance = ({Course course, AttendanceOutlook outlook});

@riverpod
Stream<Map<int, AttendanceTally>> attendanceTallies(Ref ref) =>
    ref.watch(attendanceRepositoryProvider).watchTallies();

/// Every course with its attendance outlook under the current policy,
/// most urgent first.
@riverpod
Future<List<CourseAttendance>> courseAttendance(Ref ref) async {
  final courses = await ref.watch(coursesProvider.future);
  final tallies = await ref.watch(attendanceTalliesProvider.future);
  final policy = await ref.watch(academicPolicyProvider.future);
  final items = [
    for (final course in courses)
      (
        course: course,
        outlook: AttendanceCalculator.outlook(
          tallies[course.id] ?? const AttendanceTally(),
          thresholdPercent: policy.minAttendancePercent,
          watchBuffer: policy.attendanceWatchBuffer,
        ),
      ),
  ]..sort((a, b) => _urgency(a.outlook).compareTo(_urgency(b.outlook)));
  return items;
}

/// Lower is more urgent: deepest deficit first, then smallest margin.
int _urgency(AttendanceOutlook o) => switch (o.standing) {
  AttendanceStanding.unrecoverable => -1 << 20,
  AttendanceStanding.atRisk => -(o.mustAttend ?? 0),
  AttendanceStanding.watch || AttendanceStanding.safe => o.canMiss,
  AttendanceStanding.noClasses => 1 << 20,
};
