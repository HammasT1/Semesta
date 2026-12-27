import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/attendance/data/drift_attendance_repository.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/courses/data/drift_course_repository.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/profile/data/drift_profile_repository.dart';
import 'package:taxila_one/features/profile/domain/profile.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = memoryDatabase());
  tearDown(() => db.close());

  const draft = CourseDraft(
    code: ' CS-303 ',
    title: 'Operating Systems',
    theoryCredits: 3,
    labCredits: 1,
    semester: 5,
    instructor: '  ',
  );

  group('CourseRepository', () {
    test('adds, trims, sorts and derives kind', () async {
      final repo = DriftCourseRepository(db);
      await repo.add(draft);
      await repo.add(
        const CourseDraft(
          code: 'AB-100',
          title: 'Lab only',
          theoryCredits: 0,
          labCredits: 1,
          semester: 5,
        ),
      );
      final courses = await repo.watchAll().first;
      expect(courses.map((c) => c.code), ['AB-100', 'CS-303']);
      expect(courses.first.kind, CourseKind.lab);
      expect(courses.last.kind, CourseKind.theoryLab);
      expect(courses.last.creditHours, 4);
      expect(courses.last.instructor, isNull);
    });

    test('rejects a course with no credits as a StorageFailure', () async {
      final repo = DriftCourseRepository(db);
      await expectLater(
        repo.add(draft.copyWith(theoryCredits: 0, labCredits: 0)),
        throwsA(isA<StorageFailure>()),
      );
    });

    test('updating a missing course is NotFound', () async {
      final repo = DriftCourseRepository(db);
      await expectLater(
        repo.update(
          const Course(
            id: 99,
            code: 'X',
            title: 'X',
            theoryCredits: 3,
            labCredits: 0,
            semester: 1,
          ),
        ),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('deleting a course cascades to its attendance', () async {
      final courses = DriftCourseRepository(db);
      final attendance = DriftAttendanceRepository(db);
      final id = await courses.add(draft);
      await attendance.mark(
        courseId: id,
        date: DateTime(2026, 10, 2),
        status: AttendanceStatus.present,
      );
      await courses.delete(id);
      expect(await db.select(db.attendanceRecords).get(), isEmpty);
    });
  });

  group('AttendanceRepository', () {
    test('tallies exclude cancelled classes and update live', () async {
      final courseId = await DriftCourseRepository(db).add(draft);
      final repo = DriftAttendanceRepository(db);
      final emitted = <Map<int, AttendanceTally>>[];
      final sub = repo.watchTallies().listen(emitted.add);

      for (final status in [
        AttendanceStatus.present,
        AttendanceStatus.present,
        AttendanceStatus.absent,
        AttendanceStatus.cancelled,
      ]) {
        await repo.mark(
          courseId: courseId,
          date: DateTime(2026, 10, 2, 15, 45),
          status: status,
        );
      }
      await pumpEventQueue();
      await sub.cancel();

      expect(
        emitted.last[courseId],
        const AttendanceTally(attended: 2, held: 3, cancelled: 1),
      );
      final records = await repo.watchForCourse(courseId).first;
      expect(records.first.date, DateTime(2026, 10, 2), reason: 'time dropped');
    });

    test('changeStatus and delete', () async {
      final courseId = await DriftCourseRepository(db).add(draft);
      final repo = DriftAttendanceRepository(db);
      final id = await repo.mark(
        courseId: courseId,
        date: DateTime(2026, 10, 2),
        status: AttendanceStatus.absent,
      );
      await repo.changeStatus(id, AttendanceStatus.present);
      expect((await repo.watchTallies().first)[courseId]?.attended, 1);
      await repo.delete(id);
      expect(await repo.watchTallies().first, isEmpty);
      await expectLater(
        repo.changeStatus(id, AttendanceStatus.absent),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('marking for an unknown course fails (foreign keys on)', () async {
      await expectLater(
        DriftAttendanceRepository(db).mark(
          courseId: 404,
          date: DateTime(2026),
          status: AttendanceStatus.present,
        ),
        throwsA(isA<StorageFailure>()),
      );
    });
  });

  group('PolicyRepository', () {
    test('defaults, saves, validates and resets', () async {
      final repo = DriftPolicyRepository(db);
      expect(await repo.watch().first, AcademicPolicy.ugProspectus);

      final edited = AcademicPolicy.ugProspectus.copyWith(
        minAttendancePercent: 80,
      );
      await repo.save(edited);
      expect(await repo.watch().first, edited);

      expect(
        () => repo.save(edited.copyWith(minAttendancePercent: 0)),
        throwsA(isA<ValidationFailure>()),
      );

      await repo.resetToDefault();
      expect(await repo.watch().first, AcademicPolicy.ugProspectus);
    });

    test('an unreadable stored policy is reported, not hidden', () async {
      await db
          .into(db.keyValues)
          .insert(
            KeyValuesCompanion.insert(
              key: DriftPolicyRepository.key,
              value: '{"broken": true}',
            ),
          );
      await expectLater(
        DriftPolicyRepository(db).watch().first,
        throwsA(isA<StorageFailure>()),
      );
    });
  });

  group('ProfileRepository', () {
    test('null until saved, then upserts a single row', () async {
      final repo = DriftProfileRepository(db);
      expect(await repo.watch().first, isNull);
      const profile = Profile(
        name: ' Sara ',
        department: 'Software Engineering',
        session: '2023',
        semester: 5,
      );
      await repo.save(profile);
      await repo.save(profile.copyWith(semester: 6));
      final saved = await repo.watch().first;
      expect(saved?.name, 'Sara');
      expect(saved?.semester, 6);
      expect(await db.select(db.profiles).get(), hasLength(1));
    });
  });
}
