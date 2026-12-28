import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/attendance/domain/attendance_calculator.dart';

void main() {
  group('canMiss at 75%', () {
    int canMiss(int p, int t) => AttendanceCalculator.canMiss(
      attended: p,
      held: t,
      thresholdPercent: 75,
    );

    test('spec example: P=30, T=36 can miss 4', () {
      expect(canMiss(30, 36), 4);
    });

    test('matches floor((4P - 3T) / 3), minimum 0', () {
      for (var t = 0; t <= 60; t++) {
        for (var p = 0; p <= t; p++) {
          final expected = ((4 * p - 3 * t) / 3).floor();
          expect(canMiss(p, t), expected < 0 ? 0 : expected, reason: '$p/$t');
        }
      }
    });

    test('exactly at 75% can miss none', () => expect(canMiss(3, 4), 0));
    test('nothing held yet can miss none', () => expect(canMiss(0, 0), 0));
  });

  group('mustAttend at 75%', () {
    int? mustAttend(int p, int t) => AttendanceCalculator.mustAttend(
      attended: p,
      held: t,
      thresholdPercent: 75,
    );

    test('spec example: P=20, T=30 must attend 10', () {
      expect(mustAttend(20, 30), 10);
    });

    test('matches max(0, 3T - 4P)', () {
      for (var t = 0; t <= 60; t++) {
        for (var p = 0; p <= t; p++) {
          final expected = 3 * t - 4 * p;
          expect(mustAttend(p, t), expected < 0 ? 0 : expected);
        }
      }
    });

    test('nothing held yet needs nothing', () => expect(mustAttend(0, 0), 0));
  });

  group('any threshold', () {
    // Definitions straight from the meaning, checked by brute force.
    int naiveCanMiss(int p, int t, int a) {
      var k = 0;
      while (100 * p >= a * (t + k + 1)) {
        k++;
      }
      return 100 * p >= a * t ? k : 0;
    }

    int naiveMustAttend(int p, int t, int a) {
      var m = 0;
      while (100 * (p + m) < a * (t + m)) {
        m++;
      }
      return m;
    }

    test('agrees with brute force for thresholds 1-99', () {
      for (final a in [1, 33, 50, 60, 66, 75, 80, 85, 90, 99]) {
        for (var t = 0; t <= 40; t++) {
          for (var p = 0; p <= t; p++) {
            expect(
              AttendanceCalculator.canMiss(
                attended: p,
                held: t,
                thresholdPercent: a,
              ),
              naiveCanMiss(p, t, a),
              reason: 'canMiss p=$p t=$t a=$a',
            );
            expect(
              AttendanceCalculator.mustAttend(
                attended: p,
                held: t,
                thresholdPercent: a,
              ),
              naiveMustAttend(p, t, a),
              reason: 'mustAttend p=$p t=$t a=$a',
            );
          }
        }
      }
    });

    test('100% minimum: unrecoverable after one absence', () {
      expect(
        AttendanceCalculator.mustAttend(
          attended: 9,
          held: 10,
          thresholdPercent: 100,
        ),
        isNull,
      );
      expect(
        AttendanceCalculator.canMiss(
          attended: 10,
          held: 10,
          thresholdPercent: 100,
        ),
        0,
      );
    });

    test('rejects impossible tallies and thresholds', () {
      expect(
        () => AttendanceCalculator.canMiss(
          attended: 5,
          held: 4,
          thresholdPercent: 75,
        ),
        throwsArgumentError,
      );
      expect(
        () => AttendanceCalculator.canMiss(
          attended: -1,
          held: 4,
          thresholdPercent: 75,
        ),
        throwsArgumentError,
      );
      expect(
        () => AttendanceCalculator.mustAttend(
          attended: 1,
          held: 1,
          thresholdPercent: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => AttendanceCalculator.mustAttend(
          attended: 1,
          held: 1,
          thresholdPercent: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('outlook standing', () {
    AttendanceOutlook outlook(int p, int t, {int threshold = 75}) =>
        AttendanceCalculator.outlook(
          AttendanceTally(attended: p, held: t),
          thresholdPercent: threshold,
          watchBuffer: 1,
        );

    test('no classes', () {
      final o = outlook(0, 0);
      expect(o.standing, AttendanceStanding.noClasses);
      expect(o.percent, isNull);
    });

    test('safe when margin exceeds the watch buffer', () {
      final o = outlook(30, 36);
      expect(o.standing, AttendanceStanding.safe);
      expect(o.canMiss, 4);
      expect(o.mustAttend, 0);
    });

    test('watch when margin is within the buffer', () {
      expect(outlook(3, 4).standing, AttendanceStanding.watch); // 0 spare
      expect(outlook(8, 10).standing, AttendanceStanding.watch); // 1 spare
    });

    test('at risk below the minimum', () {
      final o = outlook(20, 30);
      expect(o.standing, AttendanceStanding.atRisk);
      expect(o.mustAttend, 10);
      expect(o.canMiss, 0);
    });

    test('unrecoverable at 100% after an absence', () {
      final o = outlook(9, 10, threshold: 100);
      expect(o.standing, AttendanceStanding.unrecoverable);
      expect(o.mustAttend, isNull);
    });
  });

  group('whatIf', () {
    AttendanceOutlook whatIf(int p, int t, {int attend = 0, int miss = 0}) =>
        AttendanceCalculator.whatIf(
          AttendanceTally(attended: p, held: t),
          attend: attend,
          miss: miss,
          thresholdPercent: 75,
          watchBuffer: 2,
        );

    test('nothing tried is the current outlook', () {
      final o = whatIf(30, 36);
      expect(o.tally, const AttendanceTally(attended: 30, held: 36));
      expect(o.canMiss, 4);
    });

    test('missing exactly the margin lands on the minimum', () {
      final o = whatIf(30, 36, miss: 4);
      expect(o.tally, const AttendanceTally(attended: 30, held: 40));
      expect(o.percent, 75);
      expect(o.canMiss, 0);
      expect(o.standing, AttendanceStanding.watch);
    });

    test('one more miss than the margin drops below it', () {
      final o = whatIf(30, 36, miss: 5);
      expect(o.standing, AttendanceStanding.atRisk);
      expect(o.mustAttend, 3);
    });

    test('attending the required classes recovers: P=20, T=30', () {
      expect(whatIf(20, 30, attend: 9).standing, AttendanceStanding.atRisk);
      final o = whatIf(20, 30, attend: 10);
      expect(o.percent, 75);
      expect(o.mustAttend, 0);
    });

    test('works before any class is held', () {
      final o = whatIf(0, 0, attend: 3, miss: 1);
      expect(o.percent, 75);
    });

    test('negative counts are rejected', () {
      expect(() => whatIf(1, 1, attend: -1), throwsArgumentError);
      expect(() => whatIf(1, 1, miss: -1), throwsArgumentError);
    });
  });
}
