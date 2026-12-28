import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';

void main() {
  const policy = AcademicPolicy.ugProspectus;

  test('default policy is valid', () {
    expect(policy.validate(), isEmpty);
  });

  test('grade bands use inclusive lower bounds without rounding', () {
    expect(policy.gradeFor(100).letter, 'A');
    expect(policy.gradeFor(90).letter, 'A');
    expect(policy.gradeFor(89.99).letter, 'A-');
    expect(policy.gradeFor(85).letter, 'A-');
    expect(policy.gradeFor(80).letter, 'B+');
    expect(policy.gradeFor(75).letter, 'B');
    expect(policy.gradeFor(70).letter, 'B-');
    expect(policy.gradeFor(65).letter, 'C+');
    expect(policy.gradeFor(60).letter, 'C');
    expect(policy.gradeFor(55).letter, 'C-');
    expect(policy.gradeFor(50).letter, 'D');
    expect(policy.gradeFor(49.9).letter, 'F');
    expect(policy.gradeFor(0).letter, 'F');
  });

  test('grade points by letter, case and space insensitive', () {
    expect(policy.pointsFor('A'), 4);
    expect(policy.pointsFor(' b+ '), 3.3);
    expect(policy.pointsFor('C-'), 1.7);
    expect(policy.pointsFor('F'), 0);
    expect(policy.pointsFor('E'), isNull);
  });

  test('weights per course kind sum to 100', () {
    for (final kind in CourseKind.values) {
      expect(policy.weightsFor(kind).total, 100, reason: kind.name);
    }
    expect(policy.weightsFor(CourseKind.theoryLab).finalExam, 40);
    expect(policy.weightsFor(CourseKind.theory).finalExam, 60);
    expect(policy.weightsFor(CourseKind.lab).lab, 100);
  });

  test('deficiency is strictly below 2.00', () {
    expect(policy.isDeficient(1.99), isTrue);
    expect(policy.isDeficient(2), isFalse);
  });

  test('validate reports each problem', () {
    final broken = policy.copyWith(
      minAttendancePercent: 0,
      theoryWeights: const ComponentWeights(finalExam: 90),
      gradeBands: const [
        GradeBand(letter: 'A', minPercent: 50, points: 4),
        GradeBand(letter: 'B', minPercent: 60, points: 5),
      ],
      deficientCgpaBelow: 5,
    );
    expect(
      broken.validate(),
      containsAll([
        PolicyIssue.attendanceOutOfRange,
        PolicyIssue.weightsNotHundred,
        PolicyIssue.gradeBandsNotDescending,
        PolicyIssue.gradeBandsMissingZero,
        PolicyIssue.gradePointsOutOfRange,
        PolicyIssue.deficiencyOutOfRange,
      ]),
    );
    expect(
      policy.copyWith(gradeBands: const []).validate(),
      contains(PolicyIssue.gradeBandsEmpty),
    );
    for (final letters in [
      ['A', ' '],
      ['A', 'a '],
    ]) {
      expect(
        policy
            .copyWith(
              gradeBands: [
                GradeBand(letter: letters[0], minPercent: 50, points: 4),
                GradeBand(letter: letters[1], minPercent: 0, points: 0),
              ],
            )
            .validate(),
        [PolicyIssue.gradeLettersInvalid],
        reason: '$letters',
      );
    }
  });

  test('survives a JSON round trip, with schema version', () {
    final json =
        jsonDecode(jsonEncode(policy.toJson())) as Map<String, dynamic>;
    final restored = AcademicPolicy.fromJson(json);
    expect(restored, policy);
    expect(json['schemaVersion'], AcademicPolicy.currentSchemaVersion);
  });
}
