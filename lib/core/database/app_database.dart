import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:taxila_one/core/database/tables.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

part 'app_database.g.dart';

/// The on-device source of truth. One file per data mode.
///
/// Changing the schema: add the change, bump [schemaVersion], run
/// `dart run drift_dev make-migrations`, then add a step to [migration]
/// and a test under `test/core/database/migrations`.
@DriftDatabase(
  tables: [
    Profiles,
    Courses,
    TimetableSlots,
    AttendanceRecords,
    Assessments,
    SemesterResults,
    Deadlines,
    KeyValues,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens (or creates) the database file named [name] in the app's
  /// documents directory.
  factory AppDatabase.named(String name) =>
      AppDatabase(driftDatabase(name: name));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Deletes every row in every table, children first.
  Future<void> wipe() => transaction(() async {
    for (final table in <TableInfo<Table, Object?>>[
      attendanceRecords,
      assessments,
      deadlines,
      timetableSlots,
      courses,
      semesterResults,
      profiles,
      keyValues,
    ]) {
      await delete(table).go();
    }
  });
}
