import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:taxila_one/features/courses/domain/course.dart';

part 'academic_policy.freezed.dart';
part 'academic_policy.g.dart';

/// Assessed parts of a course. Weights per [CourseKind] come from the policy.
enum AssessmentComponent { quiz, assignment, mid, lab, finalExam }

@freezed
abstract class GradeBand with _$GradeBand {
  const factory GradeBand({
    required String letter,

    /// Inclusive lower bound, in percent.
    required double minPercent,
    required double points,
  }) = _GradeBand;

  factory GradeBand.fromJson(Map<String, dynamic> json) =>
      _$GradeBandFromJson(json);
}

/// Percentage weight of each component. A valid set sums to 100.
@freezed
abstract class ComponentWeights with _$ComponentWeights {
  const factory ComponentWeights({
    @Default(0) double quizzes,
    @Default(0) double assignments,
    @Default(0) double mid,
    @Default(0) double lab,
    @Default(0) double finalExam,
  }) = _ComponentWeights;

  const ComponentWeights._();

  factory ComponentWeights.fromJson(Map<String, dynamic> json) =>
      _$ComponentWeightsFromJson(json);

  double of(AssessmentComponent component) => switch (component) {
    AssessmentComponent.quiz => quizzes,
    AssessmentComponent.assignment => assignments,
    AssessmentComponent.mid => mid,
    AssessmentComponent.lab => lab,
    AssessmentComponent.finalExam => finalExam,
  };

  double get total => quizzes + assignments + mid + lab + finalExam;
}

/// Problems that make a policy unusable. Shown in the policy editor.
enum PolicyIssue {
  attendanceOutOfRange,
  gradeBandsEmpty,
  gradeBandsNotDescending,
  gradeBandsMissingZero,
  gradePointsOutOfRange,
  gradeLettersInvalid,
  weightsNotHundred,
  deficiencyOutOfRange,
}

/// Every academic rule the app applies, in one versioned, editable object.
///
/// The defaults come from an older UG prospectus of UET Taxila and may be
/// out of date, so results built on them are labelled as estimates and the
/// student can edit the policy in Settings.
@freezed
abstract class AcademicPolicy with _$AcademicPolicy {
  const factory AcademicPolicy({
    /// Where the numbers came from, shown to the student.
    required String source,

    /// Minimum attendance, as a whole percent (1-100).
    required int minAttendancePercent,

    /// Number of missable classes at or below which a course is flagged
    /// "watch" rather than "safe". A presentation choice, not a rule.
    required int attendanceWatchBuffer,

    /// Grade bands, highest first. The last band must start at 0.
    required List<GradeBand> gradeBands,
    required ComponentWeights theoryLabWeights,
    required ComponentWeights theoryWeights,
    required ComponentWeights labWeights,

    /// A CGPA strictly below this is academically deficient.
    required double deficientCgpaBelow,

    /// Version of this object's JSON shape, for backup compatibility.
    @Default(AcademicPolicy.currentSchemaVersion) int schemaVersion,
  }) = _AcademicPolicy;

  const AcademicPolicy._();

  factory AcademicPolicy.fromJson(Map<String, dynamic> json) =>
      _$AcademicPolicyFromJson(json);

  static const int currentSchemaVersion = 1;
  static const double maxGradePoints = 4;

  static const AcademicPolicy ugProspectus = AcademicPolicy(
    source: 'UET Taxila UG prospectus (older edition)',
    minAttendancePercent: 75,
    attendanceWatchBuffer: 1,
    gradeBands: [
      GradeBand(letter: 'A', minPercent: 90, points: 4),
      GradeBand(letter: 'A-', minPercent: 85, points: 3.7),
      GradeBand(letter: 'B+', minPercent: 80, points: 3.3),
      GradeBand(letter: 'B', minPercent: 75, points: 3),
      GradeBand(letter: 'B-', minPercent: 70, points: 2.7),
      GradeBand(letter: 'C+', minPercent: 65, points: 2.3),
      GradeBand(letter: 'C', minPercent: 60, points: 2),
      GradeBand(letter: 'C-', minPercent: 55, points: 1.7),
      GradeBand(letter: 'D', minPercent: 50, points: 1),
      GradeBand(letter: 'F', minPercent: 0, points: 0),
    ],
    theoryLabWeights: ComponentWeights(
      quizzes: 10,
      assignments: 10,
      mid: 20,
      lab: 20,
      finalExam: 40,
    ),
    theoryWeights: ComponentWeights(
      quizzes: 10,
      assignments: 10,
      mid: 20,
      finalExam: 60,
    ),
    labWeights: ComponentWeights(lab: 100),
    deficientCgpaBelow: 2,
  );

  ComponentWeights weightsFor(CourseKind kind) => switch (kind) {
    CourseKind.theory => theoryWeights,
    CourseKind.lab => labWeights,
    CourseKind.theoryLab => theoryLabWeights,
  };

  /// Band for a total percentage. No rounding: 89.9% is an A-, which is the
  /// conservative reading when the prospectus is silent.
  GradeBand gradeFor(double percent) => gradeBands.firstWhere(
    (band) => percent >= band.minPercent,
    orElse: () => gradeBands.last,
  );

  /// Grade points for a letter, or `null` if the letter is not in the scale.
  double? pointsFor(String letter) {
    final normalized = letter.trim().toUpperCase();
    for (final band in gradeBands) {
      if (band.letter.toUpperCase() == normalized) return band.points;
    }
    return null;
  }

  bool isDeficient(double cgpa) => cgpa < deficientCgpaBelow;

  List<PolicyIssue> validate() {
    final issues = <PolicyIssue>[];
    if (minAttendancePercent < 1 || minAttendancePercent > 100) {
      issues.add(PolicyIssue.attendanceOutOfRange);
    }
    if (gradeBands.isEmpty) {
      issues.add(PolicyIssue.gradeBandsEmpty);
    } else {
      for (var i = 1; i < gradeBands.length; i++) {
        if (gradeBands[i].minPercent >= gradeBands[i - 1].minPercent ||
            gradeBands[i].points > gradeBands[i - 1].points) {
          issues.add(PolicyIssue.gradeBandsNotDescending);
          break;
        }
      }
      if (gradeBands.last.minPercent != 0) {
        issues.add(PolicyIssue.gradeBandsMissingZero);
      }
      if (gradeBands.any((b) => b.points < 0 || b.points > maxGradePoints)) {
        issues.add(PolicyIssue.gradePointsOutOfRange);
      }
      final letters = [
        for (final b in gradeBands) b.letter.trim().toUpperCase(),
      ];
      if (letters.any((l) => l.isEmpty) ||
          letters.toSet().length != letters.length) {
        issues.add(PolicyIssue.gradeLettersInvalid);
      }
    }
    const epsilon = 0.001;
    if ([
      theoryLabWeights,
      theoryWeights,
      labWeights,
    ].any((w) => (w.total - 100).abs() > epsilon)) {
      issues.add(PolicyIssue.weightsNotHundred);
    }
    if (deficientCgpaBelow < 0 || deficientCgpaBelow > maxGradePoints) {
      issues.add(PolicyIssue.deficiencyOutOfRange);
    }
    return issues;
  }
}
