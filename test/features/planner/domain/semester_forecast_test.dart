import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/planner/domain/semester_forecast.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/results/domain/semester_result.dart';

const AcademicPolicy policy = AcademicPolicy.ugProspectus;

SemesterResult result(int id, int semester, String code, String grade) =>
    SemesterResult(
      id: id,
      semester: semester,
      courseCode: code,
      courseTitle: code,
      creditHours: 3,
      grade: grade,
    );

/// CGPA 3.00 over 6 credits.
final List<SemesterResult> past = [
  result(1, 1, 'CS-1', 'A'),
  result(2, 1, 'MA-1', 'C'),
];

void main() {
  group('forecast', () {
    test('SGPA from planned grades, CGPA with the past', () {
      final f = SemesterPlanner.forecast(
        past: past,
        planned: [(code: 'SE-3', credits: 3, grade: 'B+')],
        policy: policy,
      );
      expect(f.sgpa, closeTo(3.3, 1e-9));
      expect(f.credits, 3);
      expect(f.cgpa, closeTo((12 + 6 + 9.9) / 9, 1e-9));
      expect(f.cgpaCredits, 9);
    });

    test('a repeated course replaces the earlier grade', () {
      final f = SemesterPlanner.forecast(
        past: [result(1, 1, 'CS-1', 'A'), result(2, 2, 'MA-102', 'F')],
        planned: [(code: 'ma 102', credits: 3, grade: 'B')],
        policy: policy,
      );
      expect(f.cgpa, closeTo((12 + 9) / 6, 1e-9));
      expect(f.cgpaCredits, 6);
    });

    test('unknown grades and an empty plan are left out', () {
      final f = SemesterPlanner.forecast(
        past: past,
        planned: [(code: 'X', credits: 3, grade: 'Z')],
        policy: policy,
      );
      expect(f.sgpa, isNull);
      expect(f.credits, 0);
      expect(f.cgpa, closeTo(3, 1e-9));
    });
  });

  group('target', () {
    TargetOutcome? target(double cgpa, {int credits = 3}) =>
        SemesterPlanner.target(
          targetCgpa: cgpa,
          past: past,
          current: [(code: 'SE-3', credits: credits)],
          policy: policy,
        );

    test('needs an SGPA, rounded up to the grade that reaches it', () {
      final t = target(3.2)! as TargetNeedsSgpa;
      expect(t.sgpa, closeTo(3.6, 1e-9));
      expect(t.band.letter, 'A-');
    });

    test('a target exactly on a grade boundary is reachable', () {
      final t = target(3)! as TargetNeedsSgpa;
      expect(t.sgpa, closeTo(3, 1e-9));
      expect(t.band.letter, 'B');
    });

    test('impossible says the best reachable CGPA', () {
      final t = target(3.5)! as TargetImpossible;
      expect(t.bestCgpa, closeTo((18 + 12) / 9, 1e-9));
    });

    test('secured when even the lowest grades keep it', () {
      expect(target(2), isA<TargetSecured>());
    });

    test('no current credits: nothing to plan', () {
      expect(
        SemesterPlanner.target(
          targetCgpa: 3,
          past: past,
          current: const [],
          policy: policy,
        ),
        isNull,
      );
    });

    test('a retaken course frees its old credits', () {
      final t = SemesterPlanner.target(
        targetCgpa: 3,
        past: [result(1, 1, 'CS-1', 'A'), result(2, 2, 'MA-1', 'F')],
        current: [(code: 'MA-1', credits: 3)],
        policy: policy,
      )!;
      // Remaining: 12 points over 3 credits. (3 x 6 - 12) / 3 = 2.
      expect((t as TargetNeedsSgpa).sgpa, closeTo(2, 1e-9));
      expect(t.band.letter, 'C');
    });
  });
}
