import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/demo/demo_seeder.dart';
import 'package:taxila_one/features/attendance/data/drift_attendance_repository.dart';
import 'package:taxila_one/features/attendance/domain/attendance_calculator.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = memoryDatabase());
  tearDown(() => db.close());

  // A Wednesday mid-morning, and a Sunday, to check the demo is varied
  // whatever day it is opened.
  for (final now in [
    DateTime(2026, 10, 14, 10, 30),
    DateTime(2026, 10, 18, 20),
  ]) {
    test('seeds every table and shows all standings (now=$now)', () async {
      final seeder = DemoSeeder(db, now: now);
      expect(await seeder.isSeeded(), isFalse);
      await seeder.seed();
      expect(await seeder.isSeeded(), isTrue);

      expect(await db.select(db.courses).get(), hasLength(6));
      expect(await db.select(db.timetableSlots).get(), hasLength(15));
      expect(await db.select(db.semesterResults).get(), isNotEmpty);
      expect(await db.select(db.deadlines).get(), isNotEmpty);
      expect(await db.select(db.assessments).get(), isNotEmpty);

      final records = await db.select(db.attendanceRecords).get();
      expect(records, isNotEmpty);
      expect(
        records.every((r) => !r.date.isAfter(now)),
        isTrue,
        reason: 'no attendance in the future',
      );

      const policy = AcademicPolicy.ugProspectus;
      final tallies = await DriftAttendanceRepository(db).watchTallies().first;
      final standings = {
        for (final t in tallies.values)
          AttendanceCalculator.outlook(
            t,
            thresholdPercent: policy.minAttendancePercent,
            watchBuffer: policy.attendanceWatchBuffer,
          ).standing,
      };
      expect(
        standings,
        containsAll([
          AttendanceStanding.safe,
          AttendanceStanding.watch,
          AttendanceStanding.atRisk,
        ]),
      );
    });
  }

  test('seeding again replaces data instead of duplicating it', () async {
    final seeder = DemoSeeder(db, now: DateTime(2026, 10, 14, 10, 30));
    await seeder.seed();
    await seeder.seed();
    expect(await db.select(db.courses).get(), hasLength(6));
    expect(await db.select(db.profiles).get(), hasLength(1));
  });
}
