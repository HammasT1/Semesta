// Drift's check() pattern references the column from its own getter.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

/// Single-row table (id is always 1) with the student's profile.
@DataClassName('ProfileRow')
class Profiles extends Table {
  IntColumn get id => integer().check(id.equals(1))();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get department => text().withLength(min: 1, max: 80)();
  TextColumn get session => text().withLength(min: 1, max: 20)();
  IntColumn get semester => integer().check(semester.isBetweenValues(1, 12))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CourseRow')
class Courses extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().withLength(min: 1, max: 20)();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  IntColumn get theoryCredits =>
      integer().check(theoryCredits.isBetweenValues(0, 6))();
  IntColumn get labCredits =>
      integer().check(labCredits.isBetweenValues(0, 6))();
  IntColumn get semester => integer().check(semester.isBetweenValues(1, 12))();
  TextColumn get instructor => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (theory_credits + lab_credits > 0)',
  ];
}

@DataClassName('TimetableSlotRow')
@TableIndex(name: 'slots_weekday', columns: {#weekday, #startMinute})
class TimetableSlots extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  IntColumn get weekday => integer().check(weekday.isBetweenValues(1, 7))();
  IntColumn get startMinute =>
      integer().check(startMinute.isBetweenValues(0, 1439))();
  IntColumn get endMinute =>
      integer().check(endMinute.isBetweenValues(1, 1440))();
  TextColumn get room => text().withLength(max: 60)();
  TextColumn get kind => textEnum<SessionKind>()();

  @override
  List<String> get customConstraints => ['CHECK (end_minute > start_minute)'];
}

@DataClassName('AttendanceRecordRow')
@TableIndex(name: 'attendance_course_date', columns: {#courseId, #date})
class AttendanceRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get date => dateTime()();
  TextColumn get status => textEnum<AttendanceStatus>()();
  IntColumn get slotId => integer().nullable().references(
    TimetableSlots,
    #id,
    onDelete: KeyAction.setNull,
  )();
}

@DataClassName('AssessmentRow')
class Assessments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  TextColumn get component => textEnum<AssessmentComponent>()();
  TextColumn get title => text().withLength(min: 1, max: 80)();
  RealColumn get total => real().check(total.isBiggerThanValue(0))();
  RealColumn get obtained => real().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (obtained IS NULL OR (obtained >= 0 AND obtained <= total))',
  ];
}

@DataClassName('SemesterResultRow')
class SemesterResults extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get semester => integer().check(semester.isBetweenValues(1, 12))();
  TextColumn get courseCode => text().withLength(min: 1, max: 20)();
  TextColumn get courseTitle => text().withLength(min: 1, max: 120)();
  IntColumn get creditHours =>
      integer().check(creditHours.isBetweenValues(1, 12))();
  TextColumn get grade => text().withLength(min: 1, max: 3)();
}

@DataClassName('DeadlineRow')
@TableIndex(name: 'deadlines_due', columns: {#dueAt})
class Deadlines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId => integer().nullable().references(
    Courses,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get kind => textEnum<DeadlineKind>()();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  DateTimeColumn get dueAt => dateTime()();
  TextColumn get priority => textEnum<DeadlinePriority>()();
  IntColumn get reminderMinutesBefore => integer().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get notes => text().nullable()();
}

/// Small key-value store for per-mode settings, such as the edited
/// academic policy (as JSON).
@DataClassName('KeyValueRow')
class KeyValues extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
