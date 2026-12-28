import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/attendance/data/drift_attendance_repository.dart';
import 'package:taxila_one/features/backup/domain/backup.dart';
import 'package:taxila_one/features/courses/data/drift_course_repository.dart';
import 'package:taxila_one/features/deadlines/data/drift_deadline_repository.dart';
import 'package:taxila_one/features/planner/data/drift_assessment_repository.dart';
import 'package:taxila_one/features/planner/data/drift_planner_prefs_repository.dart';
import 'package:taxila_one/features/planner/domain/planner_prefs.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/profile/data/drift_profile_repository.dart';
import 'package:taxila_one/features/results/data/drift_results_repository.dart';
import 'package:taxila_one/features/timetable/data/drift_timetable_repository.dart';

/// Reads one mode's database into a [BackupData] and writes one back.
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  Future<BackupData> export({required DateTime now}) => guardStorage(
    'export backup',
    () => _db.transaction(() async {
      final profile = await _db.select(_db.profiles).getSingleOrNull();
      final values = {
        for (final kv in await _db.select(_db.keyValues).get())
          kv.key: kv.value,
      };
      final policy = values[DriftPolicyRepository.key];
      final planner = values[DriftPlannerPrefsRepository.key];
      return BackupData(
        app: BackupData.appId,
        format: BackupData.currentFormat,
        exportedAt: now,
        profile: profile == null
            ? null
            : DriftProfileRepository.toEntity(profile),
        courses: [
          for (final r in await _db.select(_db.courses).get())
            DriftCourseRepository.toEntity(r),
        ],
        slots: [
          for (final r in await _db.select(_db.timetableSlots).get())
            DriftTimetableRepository.toEntity(r),
        ],
        attendance: [
          for (final r in await _db.select(_db.attendanceRecords).get())
            DriftAttendanceRepository.toEntity(r),
        ],
        assessments: [
          for (final r in await _db.select(_db.assessments).get())
            DriftAssessmentRepository.toEntity(r),
        ],
        results: [
          for (final r in await _db.select(_db.semesterResults).get())
            DriftResultsRepository.toEntity(r),
        ],
        deadlines: [
          for (final r in await _db.select(_db.deadlines).get())
            DriftDeadlineRepository.toEntity(r),
        ],
        policy: policy == null
            ? null
            : AcademicPolicy.fromJson(
                jsonDecode(policy) as Map<String, dynamic>,
              ),
        planner: planner == null
            ? null
            : PlannerPrefs.fromJson(
                jsonDecode(planner) as Map<String, dynamic>,
              ),
      );
    }),
  );

  /// Replaces everything in this database with [data], all or nothing.
  /// Throws [BackupFailure] if the backup breaks any rule (a dangling
  /// link, an invalid policy, a value out of range); the existing data is
  /// then untouched.
  Future<void> restore(BackupData data) async {
    final policy = data.policy;
    if (policy != null && policy.validate().isNotEmpty) {
      throw const BackupFailure('backup policy is invalid');
    }
    try {
      await _db.transaction(() async {
        await _db.wipe();
        await _insertAll(data);
      });
    } on Exception catch (e) {
      throw BackupFailure('backup could not be restored', cause: e);
    }
  }

  Future<void> _insertAll(BackupData data) async {
    final profile = data.profile;
    if (profile != null) {
      await _db
          .into(_db.profiles)
          .insert(
            ProfilesCompanion.insert(
              id: const Value(1),
              name: profile.name,
              department: profile.department,
              session: profile.session,
              semester: profile.semester,
            ),
          );
    }
    // Parents before children, so every link already has its target.
    for (final c in data.courses) {
      await _db
          .into(_db.courses)
          .insert(
            CoursesCompanion.insert(
              id: Value(c.id),
              code: c.code,
              title: c.title,
              theoryCredits: c.theoryCredits,
              labCredits: c.labCredits,
              semester: c.semester,
              instructor: Value(c.instructor),
            ),
          );
    }
    for (final s in data.slots) {
      await _db
          .into(_db.timetableSlots)
          .insert(
            TimetableSlotsCompanion.insert(
              id: Value(s.id),
              courseId: s.courseId,
              weekday: s.weekday,
              startMinute: s.startMinute,
              endMinute: s.endMinute,
              room: s.room,
              kind: s.kind,
            ),
          );
    }
    for (final a in data.attendance) {
      await _db
          .into(_db.attendanceRecords)
          .insert(
            AttendanceRecordsCompanion.insert(
              id: Value(a.id),
              courseId: a.courseId,
              date: a.date,
              status: a.status,
              slotId: Value(a.slotId),
            ),
          );
    }
    for (final a in data.assessments) {
      await _db
          .into(_db.assessments)
          .insert(
            AssessmentsCompanion.insert(
              id: Value(a.id),
              courseId: a.courseId,
              component: a.component,
              title: a.title,
              total: a.total,
              obtained: Value(a.obtained),
            ),
          );
    }
    for (final r in data.results) {
      await _db
          .into(_db.semesterResults)
          .insert(
            SemesterResultsCompanion.insert(
              id: Value(r.id),
              semester: r.semester,
              courseCode: r.courseCode,
              courseTitle: r.courseTitle,
              creditHours: r.creditHours,
              grade: r.grade,
            ),
          );
    }
    for (final d in data.deadlines) {
      await _db
          .into(_db.deadlines)
          .insert(
            DeadlinesCompanion.insert(
              id: Value(d.id),
              courseId: Value(d.courseId),
              kind: d.kind,
              title: d.title,
              dueAt: d.dueAt,
              priority: d.priority,
              reminderMinutesBefore: Value(d.reminderMinutesBefore),
              completedAt: Value(d.completedAt),
              notes: Value(d.notes),
            ),
          );
    }
    final policy = data.policy;
    if (policy != null) {
      await _db
          .into(_db.keyValues)
          .insert(
            KeyValuesCompanion.insert(
              key: DriftPolicyRepository.key,
              value: jsonEncode(policy.toJson()),
            ),
          );
    }
    final planner = data.planner;
    if (planner != null) {
      await _db
          .into(_db.keyValues)
          .insert(
            KeyValuesCompanion.insert(
              key: DriftPlannerPrefsRepository.key,
              value: jsonEncode(planner.toJson()),
            ),
          );
    }
  }
}
