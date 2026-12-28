import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/demo/demo_seeder.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/backup/data/backup_repository.dart';
import 'package:taxila_one/features/backup/domain/backup.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

import '../../helpers/test_database.dart';

void main() {
  final now = DateTime(2026, 10, 14, 10, 30);

  group('codec', () {
    Matcher failure({bool tooNew = false}) =>
        throwsA(isA<BackupFailure>().having((f) => f.tooNew, 'tooNew', tooNew));

    String file(Map<String, Object?> extra) => jsonEncode({
      'app': BackupData.appId,
      'format': 1,
      'exportedAt': now.toIso8601String(),
      ...extra,
    });

    test('reads an empty backup', () {
      final data = BackupCodec.decode(file({}));
      expect(data.exportedAt, now);
      expect(data.courses, isEmpty);
      expect(data.policy, isNull);
    });

    test('rejects text that is not a backup of this app', () {
      expect(() => BackupCodec.decode('not json'), failure());
      expect(() => BackupCodec.decode('[1, 2]'), failure());
      expect(
        () => BackupCodec.decode(jsonEncode({'app': 'other', 'format': 1})),
        failure(),
      );
      expect(
        () => BackupCodec.decode(jsonEncode({'app': BackupData.appId})),
        failure(),
      );
      expect(
        () => BackupCodec.decode(
          file({
            'courses': [
              {'id': 'one'},
            ],
          }),
        ),
        failure(),
      );
    });

    test('says when the backup comes from a newer app', () {
      expect(
        () => BackupCodec.decode(file({'format': 99})),
        failure(tooNew: true),
      );
    });
  });

  group('repository', () {
    late AppDatabase source;
    late AppDatabase target;

    setUp(() async {
      source = memoryDatabase();
      target = memoryDatabase();
      await DemoSeeder(source, now: now).seed();
    });

    tearDown(() async {
      await source.close();
      await target.close();
    });

    Future<BackupData> roundTrip(AppDatabase db) async => BackupCodec.decode(
      BackupCodec.encode(await BackupRepository(db).export(now: now)),
    );

    test('export, encode, decode and restore keep everything', () async {
      await DriftPolicyRepository(source)
          .save(AcademicPolicy.ugProspectus.copyWith(minAttendancePercent: 80));
      final exported = await roundTrip(source);
      expect(exported.courses, isNotEmpty);
      expect(exported.slots, isNotEmpty);
      expect(exported.attendance, isNotEmpty);
      expect(exported.results, isNotEmpty);
      expect(exported.deadlines, hasLength(8));
      expect(exported.policy?.minAttendancePercent, 80);

      await BackupRepository(target).restore(exported);
      final restored = await roundTrip(target);
      expect(restored, exported);
    });

    test('a broken backup leaves the existing data untouched', () async {
      final before = await roundTrip(source);
      final broken = before.copyWith(
        slots: [
          ...before.slots,
          // Points at a course the backup does not have.
          before.slots.first.copyWith(id: 9999, courseId: 9999),
        ],
      );
      await expectLater(
        BackupRepository(source).restore(broken),
        throwsA(isA<BackupFailure>()),
      );
      expect(await roundTrip(source), before);
    });

    test('an invalid policy is refused before anything changes', () async {
      final before = await roundTrip(source);
      final bad = before.copyWith(
        policy: AcademicPolicy.ugProspectus.copyWith(gradeBands: const []),
      );
      await expectLater(
        BackupRepository(source).restore(bad),
        throwsA(isA<BackupFailure>()),
      );
      expect(await roundTrip(source), before);
    });

    test('slots keep their weekday and time', () async {
      final exported = await roundTrip(source);
      await BackupRepository(target).restore(exported);
      final slot = (await roundTrip(target)).slots.first;
      expect(slot, isA<TimetableSlot>());
      expect(slot, exported.slots.first);
    });
  });
}
