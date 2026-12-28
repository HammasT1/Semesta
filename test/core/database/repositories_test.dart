import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/attendance/data/drift_attendance_repository.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/courses/data/drift_course_repository.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/deadlines/data/drift_deadline_repository.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/planner/data/drift_assessment_repository.dart';
import 'package:taxila_one/features/planner/data/drift_planner_prefs_repository.dart';
import 'package:taxila_one/features/planner/domain/assessment.dart';
import 'package:taxila_one/features/planner/domain/planner_prefs.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/profile/data/drift_profile_repository.dart';
import 'package:taxila_one/features/profile/domain/profile.dart';
import 'package:taxila_one/features/results/data/drift_results_repository.dart';
import 'package:taxila_one/features/results/domain/semester_result.dart';
import 'package:taxila_one/features/timetable/data/drift_timetable_repository.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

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

    test('a timetable slot holds one record per day', () async {
      final courseId = await DriftCourseRepository(db).add(draft);
      final slotId = await DriftTimetableRepository(db).save(
        TimetableSlot(
          id: 0,
          courseId: courseId,
          weekday: DateTime.friday,
          startMinute: 9 * 60,
          endMinute: 10 * 60,
          room: 'R1',
          kind: SessionKind.theory,
        ),
      );
      final repo = DriftAttendanceRepository(db);
      final friday = DateTime(2026, 10, 2, 9);
      final first = await repo.mark(
        courseId: courseId,
        date: friday,
        status: AttendanceStatus.absent,
        slotId: slotId,
      );
      final second = await repo.mark(
        courseId: courseId,
        date: friday.add(const Duration(hours: 3)),
        status: AttendanceStatus.present,
        slotId: slotId,
      );
      expect(second, first, reason: 'same slot and day: changed, not added');
      final onDay = await repo.watchOnDate(friday).first;
      expect(onDay.single.status, AttendanceStatus.present);

      // Another day, or no slot (an extra class), adds a record.
      await repo.mark(
        courseId: courseId,
        date: friday.add(const Duration(days: 7)),
        status: AttendanceStatus.present,
        slotId: slotId,
      );
      await repo.mark(
        courseId: courseId,
        date: friday,
        status: AttendanceStatus.present,
      );
      await repo.mark(
        courseId: courseId,
        date: friday,
        status: AttendanceStatus.present,
      );
      expect(await repo.watchOnDate(friday).first, hasLength(3));
      expect(await repo.watchForCourse(courseId).first, hasLength(4));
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

  group('TimetableRepository', () {
    TimetableSlot slotFor(int courseId) => TimetableSlot(
      id: 0,
      courseId: courseId,
      weekday: DateTime.tuesday,
      startMinute: 600,
      endMinute: 680,
      room: ' Room 1 ',
      kind: SessionKind.lab,
    );

    test('inserts, updates, orders and deletes', () async {
      final courseId = await DriftCourseRepository(db).add(draft);
      final repo = DriftTimetableRepository(db);
      final id = await repo.save(slotFor(courseId));
      await repo.save(
        slotFor(courseId).copyWith(weekday: DateTime.monday, startMinute: 500),
      );
      final slots = await repo.watchAll().first;
      expect(slots.map((s) => s.weekday), [DateTime.monday, DateTime.tuesday]);
      expect(slots.last.room, 'Room 1');
      expect(slots.last.kind, SessionKind.lab);

      await repo.save(slots.last.copyWith(room: 'Lab 2'));
      expect((await repo.watchAll().first).last.room, 'Lab 2');

      await repo.delete(id);
      expect(await repo.watchAll().first, hasLength(1));
    });

    test('rejects a slot that ends before it starts', () async {
      final courseId = await DriftCourseRepository(db).add(draft);
      await expectLater(
        DriftTimetableRepository(db)
            .save(slotFor(courseId).copyWith(endMinute: 600)),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('updating a deleted slot is NotFound', () async {
      final courseId = await DriftCourseRepository(db).add(draft);
      await expectLater(
        DriftTimetableRepository(db).save(slotFor(courseId).copyWith(id: 77)),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  group('DeadlineRepository', () {
    test('open deadlines exclude completed ones, soonest first', () async {
      Future<void> add(String title, DateTime due, {bool done = false}) => db
          .into(db.deadlines)
          .insert(
            DeadlinesCompanion.insert(
              kind: DeadlineKind.quiz,
              title: title,
              dueAt: due,
              priority: DeadlinePriority.normal,
              completedAt: Value(done ? due : null),
            ),
          );
      await add('later', DateTime(2026, 10, 20));
      await add('done', DateTime(2026, 10, 15), done: true);
      await add('sooner', DateTime(2026, 10, 16));
      final open = await DriftDeadlineRepository(db).watchOpen().first;
      expect(open.map((d) => d.title), ['sooner', 'later']);
    });
  });

  test('ResultsRepository orders by semester then code', () async {
    for (final (sem, code) in [(2, 'B'), (1, 'Z'), (1, 'A')]) {
      await db
          .into(db.semesterResults)
          .insert(
            SemesterResultsCompanion.insert(
              semester: sem,
              courseCode: code,
              courseTitle: code,
              creditHours: 3,
              grade: 'A',
            ),
          );
    }
    final results = await DriftResultsRepository(db).watchAll().first;
    expect(results.map((r) => r.courseCode), ['A', 'Z', 'B']);
  });

  group('AssessmentRepository', () {
    test('saves, validates, updates and deletes', () async {
      final courseId = await DriftCourseRepository(db).add(draft);
      final repo = DriftAssessmentRepository(db);
      final quiz = Assessment(
        id: 0,
        courseId: courseId,
        component: AssessmentComponent.quiz,
        title: ' Quiz 1 ',
        total: 10,
      );
      final id = await repo.save(quiz);
      expect((await repo.watchAll().first).single.title, 'Quiz 1');

      await repo.save(quiz.copyWith(id: id, obtained: 7.5));
      expect((await repo.watchAll().first).single.obtained, 7.5);

      for (final bad in [
        quiz.copyWith(title: '  '),
        quiz.copyWith(total: 0),
        quiz.copyWith(obtained: 11),
        quiz.copyWith(obtained: -1),
      ]) {
        expect(() => repo.save(bad), throwsA(isA<ValidationFailure>()));
      }
      await expectLater(
        repo.save(quiz.copyWith(id: 999)),
        throwsA(isA<NotFoundFailure>()),
      );

      await repo.delete(id);
      expect(await repo.watchAll().first, isEmpty);
    });
  });

  group('ResultsRepository writes', () {
    test('saves, normalizes, validates and deletes', () async {
      final repo = DriftResultsRepository(db);
      const r = SemesterResult(
        id: 0,
        semester: 2,
        courseCode: ' MA-102 ',
        courseTitle: 'Linear Algebra',
        creditHours: 3,
        grade: ' b+ ',
      );
      final id = await repo.save(r);
      final saved = (await repo.watchAll().first).single;
      expect(saved.courseCode, 'MA-102');
      expect(saved.grade, 'B+');

      await repo.save(r.copyWith(id: id, grade: 'A'));
      expect((await repo.watchAll().first).single.grade, 'A');

      for (final bad in [
        r.copyWith(semester: 0),
        r.copyWith(creditHours: 13),
        r.copyWith(courseCode: ' '),
        r.copyWith(courseTitle: ''),
        r.copyWith(grade: 'ABCD'),
      ]) {
        expect(() => repo.save(bad), throwsA(isA<ValidationFailure>()));
      }
      await repo.delete(id);
      expect(await repo.watchAll().first, isEmpty);
    });
  });

  test('PlannerPrefsRepository sets and clears choices', () async {
    final repo = DriftPlannerPrefsRepository(db);
    expect(await repo.watch().first, const PlannerPrefs());
    await repo.setExpectedGrade(3, 'B+');
    await repo.setExpectedGrade(4, 'A');
    await repo.setTargetCgpa(3.25);
    await repo.setExpectedGrade(4, null);
    expect(
      await repo.watch().first,
      const PlannerPrefs(expectedGrades: {3: 'B+'}, targetCgpa: 3.25),
    );
    await repo.setTargetCgpa(null);
    expect((await repo.watch().first).targetCgpa, isNull);
  });
}
