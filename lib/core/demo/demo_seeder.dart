import 'dart:math';

import 'package:drift/drift.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

/// Fills the demo database with clearly fictional data that looks like a
/// real 5th-semester Software Engineering timetable. Dates are relative to
/// [now] so the demo always feels current: classes today, deadlines this
/// week, and attendance from the past seven weeks.
///
/// Attendance follows a fixed pattern per course (every n-th class
/// missed), so the demo shows every standing (safe, watch, at risk)
/// whatever day it is opened.
class DemoSeeder {
  DemoSeeder(this._db, {required this.now});

  final AppDatabase _db;
  final DateTime now;

  static const weeksElapsed = 7;

  /// Every n-th class across the timetable is cancelled.
  static const _cancelEvery = 17;

  Future<bool> isSeeded() async =>
      await _db.select(_db.profiles).getSingleOrNull() != null;

  /// Replaces everything in the demo database with fresh demo data.
  Future<void> seed() => guardStorage(
    'seed demo data',
    () => _db.transaction(() async {
      await _db.wipe();
      await _insertProfile();
      final courseIds = await _insertCourses();
      final slots = await _insertTimetable(courseIds);
      await _insertAttendance(slots);
      await _insertAssessments(courseIds);
      await _insertResults();
      await _insertDeadlines(courseIds);
    }),
  );

  Future<void> _insertProfile() => _db
      .into(_db.profiles)
      .insert(
        ProfilesCompanion.insert(
          id: const Value(1),
          name: 'Demo Student',
          department: 'Software Engineering',
          session: '2023',
          semester: 5,
        ),
      );

  static const _courses = [
    // code, title, theory, lab, instructor, miss every n-th class
    ('SE-301', 'Software Design and Architecture', 3, 0, 'Dr. Example A', 12),
    ('CS-303', 'Operating Systems', 3, 1, 'Dr. Example B', 7),
    ('CS-305', 'Computer Networks', 3, 1, 'Engr. Example C', 4),
    ('SE-307', 'Software Quality Engineering', 3, 0, 'Dr. Example D', 9),
    ('CS-309', 'Web Engineering', 2, 1, 'Engr. Example E', 3),
    ('HU-311', 'Professional Practices', 2, 0, 'Ms. Example F', 6),
  ];

  Future<Map<String, int>> _insertCourses() async {
    final ids = <String, int>{};
    for (final c in _courses) {
      ids[c.$1] = await _db
          .into(_db.courses)
          .insert(
            CoursesCompanion.insert(
              code: c.$1,
              title: c.$2,
              theoryCredits: c.$3,
              labCredits: c.$4,
              semester: 5,
              instructor: Value(c.$5),
            ),
          );
    }
    return ids;
  }

  static int _t(int hour, int minute) => hour * 60 + minute;

  static final List<(int, String, int, int, String, SessionKind)> _timetable = [
    // weekday, course, start, end, room, kind
    (
      DateTime.monday,
      'SE-301',
      _t(8, 30),
      _t(9, 50),
      'Room 101',
      SessionKind.theory,
    ),
    (
      DateTime.monday,
      'CS-305',
      _t(10, 0),
      _t(11, 20),
      'Room 204',
      SessionKind.theory,
    ),
    (
      DateTime.monday,
      'CS-303',
      _t(14, 0),
      _t(17, 0),
      'OS Lab',
      SessionKind.lab,
    ),
    (
      DateTime.tuesday,
      'CS-303',
      _t(8, 30),
      _t(9, 50),
      'Room 204',
      SessionKind.theory,
    ),
    (
      DateTime.tuesday,
      'SE-307',
      _t(10, 0),
      _t(11, 20),
      'Room 101',
      SessionKind.theory,
    ),
    (
      DateTime.tuesday,
      'HU-311',
      _t(11, 30),
      _t(12, 50),
      'Room 12',
      SessionKind.theory,
    ),
    (
      DateTime.wednesday,
      'CS-309',
      _t(8, 30),
      _t(9, 50),
      'Room 105',
      SessionKind.theory,
    ),
    (
      DateTime.wednesday,
      'SE-301',
      _t(10, 0),
      _t(11, 20),
      'Room 101',
      SessionKind.theory,
    ),
    (
      DateTime.wednesday,
      'CS-305',
      _t(14, 0),
      _t(17, 0),
      'Networks Lab',
      SessionKind.lab,
    ),
    (
      DateTime.thursday,
      'CS-305',
      _t(8, 30),
      _t(9, 50),
      'Room 204',
      SessionKind.theory,
    ),
    (
      DateTime.thursday,
      'CS-303',
      _t(10, 0),
      _t(11, 20),
      'Room 204',
      SessionKind.theory,
    ),
    (
      DateTime.thursday,
      'CS-309',
      _t(14, 0),
      _t(17, 0),
      'Web Lab',
      SessionKind.lab,
    ),
    (
      DateTime.friday,
      'SE-307',
      _t(8, 30),
      _t(9, 50),
      'Room 101',
      SessionKind.theory,
    ),
    (
      DateTime.friday,
      'HU-311',
      _t(10, 0),
      _t(11, 20),
      'Room 12',
      SessionKind.theory,
    ),
    (
      DateTime.friday,
      'CS-309',
      _t(11, 30),
      _t(12, 50),
      'Room 105',
      SessionKind.theory,
    ),
  ];

  Future<List<(int slotId, int courseId, int weekday, int start, int every)>>
  _insertTimetable(Map<String, int> courseIds) async {
    final missEvery = {for (final c in _courses) c.$1: c.$6};
    final slots = <(int, int, int, int, int)>[];
    for (final s in _timetable) {
      final courseId = courseIds[s.$2]!;
      final id = await _db
          .into(_db.timetableSlots)
          .insert(
            TimetableSlotsCompanion.insert(
              courseId: courseId,
              weekday: s.$1,
              startMinute: s.$3,
              endMinute: s.$4,
              room: s.$5,
              kind: s.$6,
            ),
          );
      slots.add((id, courseId, s.$1, s.$3, missEvery[s.$2]!));
    }
    return slots;
  }

  /// One record per class from the start of the term until now. Classes
  /// later today are left unmarked so the demo has something to mark.
  Future<void> _insertAttendance(List<(int, int, int, int, int)> slots) async {
    final seenPerCourse = <int, int>{};
    var classCount = 0;
    final today = DateTime(now.year, now.month, now.day);
    final termStart = today.subtract(const Duration(days: weeksElapsed * 7));
    final nowMinute = now.hour * 60 + now.minute;
    await _db.batch((batch) {
      for (
        var day = termStart;
        !day.isAfter(today);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        for (final (slotId, courseId, weekday, start, missEvery) in slots) {
          if (day.weekday != weekday) continue;
          if (day == today && start > nowMinute) continue;
          classCount++;
          final AttendanceStatus status;
          if (classCount % _cancelEvery == 0) {
            status = AttendanceStatus.cancelled;
          } else {
            final seen = seenPerCourse.update(
              courseId,
              (n) => n + 1,
              ifAbsent: () => 1,
            );
            status = seen % missEvery == 0
                ? AttendanceStatus.absent
                : AttendanceStatus.present;
          }
          batch.insert(
            _db.attendanceRecords,
            AttendanceRecordsCompanion.insert(
              courseId: courseId,
              date: day,
              status: status,
              slotId: Value(slotId),
            ),
          );
        }
      }
    });
  }

  Future<void> _insertAssessments(Map<String, int> courseIds) async {
    final random = Random(7);
    await _db.batch((batch) {
      void add(
        String code,
        AssessmentComponent component,
        String title,
        double total,
        double? fraction,
      ) {
        batch.insert(
          _db.assessments,
          AssessmentsCompanion.insert(
            courseId: courseIds[code]!,
            component: component,
            title: title,
            total: total,
            obtained: Value(
              fraction == null
                  ? null
                  : (total * fraction * 2).roundToDouble() / 2,
            ),
          ),
        );
      }

      for (final c in _courses) {
        final code = c.$1;
        final hasTheory = c.$3 > 0;
        final hasLab = c.$4 > 0;
        // Courses with more absences also score a little lower.
        final base = 0.62 + c.$6 * 0.02;
        double score() => (base + random.nextDouble() * 0.2).clamp(0.3, 1);
        if (hasTheory) {
          add(code, AssessmentComponent.quiz, 'Quiz 1', 10, score());
          add(code, AssessmentComponent.quiz, 'Quiz 2', 10, score());
          add(code, AssessmentComponent.quiz, 'Quiz 3', 10, null);
          add(
            code,
            AssessmentComponent.assignment,
            'Assignment 1',
            20,
            score(),
          );
          add(code, AssessmentComponent.assignment, 'Assignment 2', 20, null);
          add(code, AssessmentComponent.mid, 'Mid term', 30, score());
          add(code, AssessmentComponent.finalExam, 'Final exam', 60, null);
        }
        if (hasLab) {
          add(code, AssessmentComponent.lab, 'Lab work', 50, score());
          add(code, AssessmentComponent.lab, 'Lab exam', 50, null);
        }
      }
    });
  }

  static const _results = [
    // semester, code, title, credits, grade
    (1, 'CS-101', 'Introduction to Computing', 3, 'A-'),
    (1, 'CS-101L', 'Introduction to Computing Lab', 1, 'A'),
    (1, 'MA-101', 'Calculus and Analytical Geometry', 3, 'B'),
    (1, 'HU-101', 'Functional English', 3, 'B+'),
    (1, 'PH-101', 'Applied Physics', 3, 'C+'),
    (1, 'IS-101', 'Islamic Studies', 2, 'A-'),
    (2, 'CS-102', 'Programming Fundamentals', 3, 'B+'),
    (2, 'CS-102L', 'Programming Fundamentals Lab', 1, 'A'),
    (2, 'MA-102', 'Linear Algebra', 3, 'F'),
    (2, 'HU-102', 'Communication Skills', 3, 'B'),
    (2, 'EE-102', 'Digital Logic Design', 3, 'C'),
    (2, 'EE-102L', 'Digital Logic Design Lab', 1, 'B+'),
    (3, 'CS-201', 'Object Oriented Programming', 3, 'A-'),
    (3, 'CS-201L', 'Object Oriented Programming Lab', 1, 'A'),
    (3, 'CS-203', 'Discrete Structures', 3, 'B-'),
    (3, 'SE-201', 'Software Requirements Engineering', 3, 'B+'),
    (3, 'MA-201', 'Probability and Statistics', 3, 'C+'),
    (4, 'CS-202', 'Data Structures and Algorithms', 3, 'B'),
    (4, 'CS-202L', 'Data Structures and Algorithms Lab', 1, 'A-'),
    (4, 'CS-204', 'Database Systems', 3, 'B+'),
    (4, 'SE-202', 'Software Construction', 3, 'A-'),
    // Repeated after the F in semester 2; only this attempt counts.
    (4, 'MA-102', 'Linear Algebra', 3, 'C+'),
  ];

  Future<void> _insertResults() => _db.batch((batch) {
    for (final r in _results) {
      batch.insert(
        _db.semesterResults,
        SemesterResultsCompanion.insert(
          semester: r.$1,
          courseCode: r.$2,
          courseTitle: r.$3,
          creditHours: r.$4,
          grade: r.$5,
        ),
      );
    }
  });

  Future<void> _insertDeadlines(Map<String, int> courseIds) {
    final today = DateTime(now.year, now.month, now.day);
    DateTime at(int days, int hour, [int minute = 0]) =>
        DateTime(today.year, today.month, today.day + days, hour, minute);
    final items = [
      (
        'CS-309',
        DeadlineKind.assignment,
        'Responsive portfolio page',
        at(1, 23, 59),
        DeadlinePriority.high,
        24 * 60,
        false,
      ),
      (
        'CS-303',
        DeadlineKind.quiz,
        'Quiz 3: CPU scheduling',
        at(2, 8, 30),
        DeadlinePriority.normal,
        12 * 60,
        false,
      ),
      (
        'SE-301',
        DeadlineKind.project,
        'Architecture document, draft 1',
        at(5, 17),
        DeadlinePriority.high,
        24 * 60,
        false,
      ),
      (
        'CS-305',
        DeadlineKind.assignment,
        'Subnetting problem set',
        at(6, 23, 59),
        DeadlinePriority.normal,
        24 * 60,
        false,
      ),
      (
        'SE-307',
        DeadlineKind.quiz,
        'Quiz 3: test design',
        at(9, 8, 30),
        DeadlinePriority.low,
        null,
        false,
      ),
      (
        null,
        DeadlineKind.other,
        'Submit hostel form',
        at(11, 12),
        DeadlinePriority.low,
        60,
        false,
      ),
      (
        'CS-303',
        DeadlineKind.exam,
        'Final exams begin',
        at(38, 9),
        DeadlinePriority.high,
        7 * 24 * 60,
        false,
      ),
      (
        'HU-311',
        DeadlineKind.assignment,
        'Case study reflection',
        at(-2, 23, 59),
        DeadlinePriority.normal,
        null,
        true,
      ),
    ];
    return _db.batch((batch) {
      for (final d in items) {
        batch.insert(
          _db.deadlines,
          DeadlinesCompanion.insert(
            courseId: Value(d.$1 == null ? null : courseIds[d.$1]),
            kind: d.$2,
            title: d.$3,
            dueAt: d.$4,
            priority: d.$5,
            reminderMinutesBefore: Value(d.$6),
            completedAt: Value(
              d.$7 ? d.$4.subtract(const Duration(days: 1)) : null,
            ),
          ),
        );
      }
    });
  }
}
