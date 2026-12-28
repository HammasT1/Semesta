import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/results/domain/gpa_calculator.dart';
import 'package:taxila_one/features/results/domain/semester_result.dart';

part 'semester_forecast.freezed.dart';

/// A current course with the grade the student expects in it.
typedef PlannedCourse = ({String code, int credits, String grade});

@freezed
abstract class SemesterForecast with _$SemesterForecast {
  const factory SemesterForecast({
    /// SGPA of the planned courses, or `null` if none has a grade.
    required double? sgpa,
    required int credits,

    /// CGPA once this semester counts, or `null` with nothing graded.
    required double? cgpa,
    required int cgpaCredits,
  }) = _SemesterForecast;
}

/// What a target CGPA asks of this semester.
sealed class TargetOutcome {
  const TargetOutcome();
}

/// Reached even with the lowest grade in every current course.
final class TargetSecured extends TargetOutcome {
  const TargetSecured();
}

/// Needs an SGPA of at least [sgpa]. [band] is the lowest grade whose
/// points reach it, as a rough "about a B+ in every course".
final class TargetNeedsSgpa extends TargetOutcome {
  const TargetNeedsSgpa(this.sgpa, this.band);
  final double sgpa;
  final GradeBand band;
}

/// Out of reach this semester; [bestCgpa] is the most it can reach.
final class TargetImpossible extends TargetOutcome {
  const TargetImpossible(this.bestCgpa);
  final double bestCgpa;
}

/// Forecasts for the current semester. A current course whose code was
/// taken before is a repeat: its new grade replaces the old one in CGPA,
/// as [GpaCalculator.latestAttempts] does for past results.
abstract final class SemesterPlanner {
  static SemesterForecast forecast({
    required List<SemesterResult> past,
    required List<PlannedCourse> planned,
    required AcademicPolicy policy,
  }) {
    final graded = [
      for (final c in planned)
        if (policy.pointsFor(c.grade) case final points?)
          (code: c.code, credits: c.credits, points: points),
    ];
    final remaining = _remainingPast(past, graded.map((c) => c.code), policy);
    final all = [
      ...remaining,
      for (final c in graded) (points: c.points, credits: c.credits),
    ];
    return SemesterForecast(
      sgpa: GpaCalculator.average(
        graded.map((c) => (points: c.points, credits: c.credits)),
      ),
      credits: graded.fold(0, (sum, c) => sum + c.credits),
      cgpa: GpaCalculator.average(all),
      cgpaCredits: all.fold(0, (sum, c) => sum + c.credits),
    );
  }

  /// `null` when there are no current credits to plan with.
  static TargetOutcome? target({
    required double targetCgpa,
    required List<SemesterResult> past,
    required List<({String code, int credits})> current,
    required AcademicPolicy policy,
  }) {
    final creditsNow = current.fold(0, (sum, c) => sum + c.credits);
    if (creditsNow == 0) return null;
    final remaining = _remainingPast(past, current.map((c) => c.code), policy);
    final creditsBefore = remaining.fold(0, (sum, c) => sum + c.credits);
    final pointsBefore = remaining.fold<double>(
      0,
      (sum, c) => sum + c.points * c.credits,
    );
    final totalCredits = creditsBefore + creditsNow;
    final required = (targetCgpa * totalCredits - pointsBefore) / creditsNow;

    final bands = policy.gradeBands;
    final lowest = bands.last.points;
    final highest = bands.first.points;
    // A tiny tolerance so 3.0 exactly is not reported as unreachable
    // through floating-point noise.
    const epsilon = 1e-9;
    if (required <= lowest + epsilon) return const TargetSecured();
    if (required > highest + epsilon) {
      return TargetImpossible(
        (pointsBefore + highest * creditsNow) / totalCredits,
      );
    }
    final band = bands.reversed.firstWhere(
      (b) => b.points >= required - epsilon,
    );
    return TargetNeedsSgpa(required, band);
  }

  /// Past latest attempts that still count once [currentCodes] are
  /// retaken this semester. Unrecognized grades are left out, as in
  /// [GpaCalculator.summarize].
  static List<({double points, int credits})> _remainingPast(
    List<SemesterResult> past,
    Iterable<String> currentCodes,
    AcademicPolicy policy,
  ) {
    final retaken = currentCodes.map(GpaCalculator.normalizeCode).toSet();
    return [
      for (final r in GpaCalculator.latestAttempts(
        past.where((r) => policy.pointsFor(r.grade) != null),
      ))
        if (!retaken.contains(GpaCalculator.normalizeCode(r.courseCode)))
          (points: policy.pointsFor(r.grade)!, credits: r.creditHours),
    ];
  }
}
