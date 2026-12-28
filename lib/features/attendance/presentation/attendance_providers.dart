import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/time/ticker.dart';
import 'package:taxila_one/features/attendance/data/drift_attendance_repository.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/attendance/domain/attendance_calculator.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/timetable/domain/schedule.dart';
import 'package:taxila_one/features/timetable/presentation/timetable_providers.dart';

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

/// Today's date (midnight), changing only when the day does.
@riverpod
Future<DateTime> today(Ref ref) async {
  final now = await ref.watch(minuteTickerProvider.future);
  return DateTime(now.year, now.month, now.day);
}

@riverpod
Stream<List<AttendanceRecord>> attendanceOnDate(Ref ref, DateTime date) =>
    ref.watch(attendanceRepositoryProvider).watchOnDate(date);

/// A class on today's timetable and how it was marked, if it was.
typedef TodayClass = ({
  ClassOccurrence occurrence,
  Course course,
  AttendanceRecord? record,
});

typedef TodayAttendance = ({
  DateTime date,
  List<TodayClass> classes,

  /// False when the timetable has no classes on any day.
  bool hasTimetable,
});

@riverpod
Future<TodayAttendance> todayAttendance(Ref ref) async {
  final date = await ref.watch(todayProvider.future);
  final data = await ref.watch(timetableDataProvider.future);
  final records = await ref.watch(attendanceOnDateProvider(date).future);
  final bySlot = {for (final r in records) ?r.slotId: r};
  return (
    date: date,
    hasTimetable: data.slots.isNotEmpty,
    classes: [
      for (final o in Schedule.on(date, data.slots))
        if (data.courses[o.slot.courseId] case final course?)
          (occurrence: o, course: course, record: bySlot[o.slot.id]),
    ],
  );
}

@riverpod
Stream<List<AttendanceRecord>> courseRecords(Ref ref, int courseId) =>
    ref.watch(attendanceRepositoryProvider).watchForCourse(courseId);

typedef CourseAttendanceDetail = ({
  Course course,

  /// Newest first.
  List<AttendanceRecord> records,
  AttendanceOutlook outlook,
  AcademicPolicy policy,
});

/// One course's attendance, or `null` if the course does not exist.
@riverpod
Future<CourseAttendanceDetail?> courseAttendanceDetail(
  Ref ref,
  int courseId,
) async {
  final courses = await ref.watch(coursesByIdProvider.future);
  final course = courses[courseId];
  if (course == null) return null;
  final records = await ref.watch(courseRecordsProvider(courseId).future);
  final policy = await ref.watch(academicPolicyProvider.future);
  return (
    course: course,
    records: records,
    policy: policy,
    outlook: AttendanceCalculator.outlook(
      AttendanceTally.fromRecords(records),
      thresholdPercent: policy.minAttendancePercent,
      watchBuffer: policy.attendanceWatchBuffer,
    ),
  );
}
