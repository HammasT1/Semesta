import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/results/domain/gpa_calculator.dart';
import 'package:taxila_one/features/results/domain/semester_result.dart';

var _id = 0;
SemesterResult result(int semester, String code, int credits, String grade) =>
    SemesterResult(
      id: ++_id,
      semester: semester,
      courseCode: code,
      courseTitle: code,
      creditHours: credits,
      grade: grade,
    );

void main() {
  const policy = AcademicPolicy.ugProspectus;

  test('average is credit-weighted', () {
    // (4.0*3 + 3.0*1) / 4 = 3.75
    expect(
      GpaCalculator.average([(points: 4, credits: 3), (points: 3, credits: 1)]),
      closeTo(3.75, 1e-9),
    );
    expect(GpaCalculator.average(const []), isNull);
  });

  test('empty results give no CGPA', () {
    final summary = GpaCalculator.summarize(const [], policy);
    expect(summary.cgpa, isNull);
    expect(summary.credits, 0);
    expect(summary.semesters, isEmpty);
  });

  test('a repeated course counts only its latest grade in CGPA', () {
    final results = [
      result(1, 'CS-101', 3, 'A'), // 4.0
      result(1, 'MA-102', 3, 'F'), // 0.0, later repeated
      result(2, 'MA-102', 3, 'B'), // 3.0
    ];
    final summary = GpaCalculator.summarize(results, policy);
    // CGPA: (4*3 + 3*3) / 6 = 3.5, not (12 + 0 + 9) / 9
    expect(summary.cgpa, closeTo(3.5, 1e-9));
    expect(summary.credits, 6);

    // SGPA still shows what happened each semester.
    expect(summary.semesters[0].sgpa, closeTo(2.0, 1e-9));
    expect(summary.semesters[1].sgpa, closeTo(3.0, 1e-9));
    // CGPA after semester 1 includes the F; after semester 2 it does not.
    expect(summary.semesters[0].cgpa, closeTo(2.0, 1e-9));
    expect(summary.semesters[1].cgpa, closeTo(3.5, 1e-9));
  });

  test('course codes match ignoring case, spaces and punctuation', () {
    final latest = GpaCalculator.latestAttempts([
      result(1, 'ma-102', 3, 'F'),
      result(3, 'MA 102', 3, 'C'),
    ]);
    expect(latest.single.grade, 'C');
  });

  test('same course twice in one semester keeps the later entry', () {
    final latest = GpaCalculator.latestAttempts([
      result(2, 'X-1', 3, 'D'),
      result(2, 'X-1', 3, 'B'),
    ]);
    expect(latest.single.grade, 'B');
  });

  test('unknown grade letters are excluded and reported', () {
    final summary = GpaCalculator.summarize([
      result(1, 'A-1', 3, 'A'),
      result(1, 'A-2', 3, 'W'),
    ], policy);
    expect(summary.cgpa, closeTo(4, 1e-9));
    expect(summary.credits, 3);
    expect(summary.unrecognized.single.grade, 'W');
  });

  test('a failed course that was never repeated counts as zero', () {
    final summary = GpaCalculator.summarize([
      result(1, 'A-1', 3, 'A'),
      result(1, 'A-2', 3, 'F'),
    ], policy);
    expect(summary.cgpa, closeTo(2, 1e-9));
    expect(policy.isDeficient(summary.cgpa!), isFalse);
  });

  test("uses the policy's grade points", () {
    final custom = policy.copyWith(
      gradeBands: const [
        GradeBand(letter: 'A', minPercent: 80, points: 4),
        GradeBand(letter: 'B', minPercent: 0, points: 2.5),
      ],
    );
    final summary = GpaCalculator.summarize([result(1, 'A-1', 2, 'B')], custom);
    expect(summary.cgpa, closeTo(2.5, 1e-9));
  });
}
