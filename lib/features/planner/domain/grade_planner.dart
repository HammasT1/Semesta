import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/planner/domain/assessment.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';

part 'grade_planner.freezed.dart';

/// Marks so far in one weighted component of a course.
@freezed
abstract class ComponentStanding with _$ComponentStanding {
  const factory ComponentStanding({
    required AssessmentComponent component,

    /// Policy weight, in percent of the course total.
    required double weight,

    /// Sums over marked items only.
    required double obtained,
    required double outOf,
    required int markedItems,
    required int items,
  }) = _ComponentStanding;

  const ComponentStanding._();

  /// Share of marks obtained so far (0-1), or `null` if nothing is marked.
  double? get fraction => outOf == 0 ? null : obtained / outOf;
}

/// What the final exam must deliver for one grade.
sealed class FinalNeed {
  const FinalNeed();
}

/// Reached whatever happens in the final, even zero.
final class FinalSecured extends FinalNeed {
  const FinalSecured();
}

/// Needs at least [percent] in the final (0-100].
final class FinalNeeded extends FinalNeed {
  const FinalNeeded(this.percent);
  final double percent;
}

/// Out of reach even with full marks in the final.
final class FinalImpossible extends FinalNeed {
  const FinalImpossible();
}

/// A course's standing from its marks so far, and what the final needs.
///
/// Work that is not marked yet (other than the final) is assumed to go
/// the way marked work has gone so far: a partly marked component keeps
/// its average, and a component with no marks takes the average of the
/// marked ones. [assumed] says when the second case applied.
@freezed
abstract class CoursePlan with _$CoursePlan {
  const factory CoursePlan({
    /// Components that carry weight for this course kind, in order.
    required List<ComponentStanding> components,

    /// Percent of the course total from everything except the final,
    /// with the assumption above. `null` before anything is marked.
    required double? earned,

    /// Weight of the final exam; 0 for lab-only courses.
    required double finalWeight,

    /// Share of the final obtained (0-1) once it is marked.
    required double? finalFraction,

    /// True when a whole component had no marks and was estimated.
    required bool assumed,

    /// Items in components this course kind does not weigh (e.g. lab
    /// marks on a theory course). They are left out.
    required int ignoredItems,
  }) = _CoursePlan;

  const CoursePlan._();

  static const double _epsilon = 1e-9;

  bool get hasMarks => earned != null;

  /// The course total in percent once nothing is left to chance (the
  /// final is marked, or there is no final); otherwise `null`.
  double? get settledPercent {
    final earned = this.earned;
    if (earned == null) return null;
    if (finalWeight == 0) return earned;
    final f = finalFraction;
    return f == null ? null : earned + finalWeight * f;
  }

  /// Course total if the final goes like the rest: the default for the
  /// expected grade. `null` before anything is marked.
  double? get projectedPercent {
    final settled = settledPercent;
    if (settled != null) return settled;
    final earned = this.earned;
    if (earned == null) return null;
    final nonFinalWeight = 100 - finalWeight;
    // Average so far; with no non-final weight there is nothing to go on.
    if (nonFinalWeight <= 0) return null;
    return earned + finalWeight * (earned / nonFinalWeight);
  }

  /// What the final must deliver to reach [band]. `null` when it is no
  /// longer a question: nothing marked, the final is already marked, or
  /// the course has no final.
  FinalNeed? needFor(GradeBand band) {
    final earned = this.earned;
    if (earned == null || finalWeight == 0 || finalFraction != null) {
      return null;
    }
    final needed = (band.minPercent - earned) / finalWeight * 100;
    // Marks like 0.7 x 10 are not exact in binary; without a tolerance an
    // exact 100% could read as impossible.
    if (needed <= _epsilon) return const FinalSecured();
    if (needed > 100 + _epsilon) return const FinalImpossible();
    return FinalNeeded(needed.clamp(0, 100));
  }
}

abstract final class GradePlanner {
  static CoursePlan plan({
    required CourseKind kind,
    required AcademicPolicy policy,
    required Iterable<Assessment> assessments,
  }) {
    final weights = policy.weightsFor(kind);
    final byComponent = <AssessmentComponent, List<Assessment>>{};
    var ignored = 0;
    for (final a in assessments) {
      if (weights.of(a.component) <= 0) {
        ignored++;
      } else {
        byComponent.putIfAbsent(a.component, () => []).add(a);
      }
    }

    final components = <ComponentStanding>[
      for (final component in AssessmentComponent.values)
        if (weights.of(component) > 0)
          _standing(component, weights.of(component), byComponent[component]),
    ];

    final nonFinal = components.where(
      (c) => c.component != AssessmentComponent.finalExam,
    );
    final marked = nonFinal.where((c) => c.fraction != null);
    final markedWeight = marked.fold<double>(0, (sum, c) => sum + c.weight);
    final markedPoints = marked.fold<double>(
      0,
      (sum, c) => sum + c.weight * c.fraction!,
    );
    final unmarkedWeight = nonFinal
        .where((c) => c.fraction == null)
        .fold<double>(0, (sum, c) => sum + c.weight);

    final finalStanding = components
        .where((c) => c.component == AssessmentComponent.finalExam)
        .firstOrNull;

    double? earned;
    if (markedWeight > 0) {
      final average = markedPoints / markedWeight;
      earned = markedPoints + unmarkedWeight * average;
    } else if (nonFinal.isEmpty) {
      // Everything rides on the final, so there is nothing to estimate.
      earned = 0;
    }

    return CoursePlan(
      components: components,
      earned: earned,
      finalWeight: finalStanding?.weight ?? 0,
      finalFraction: finalStanding?.fraction,
      assumed: earned != null && markedWeight > 0 && unmarkedWeight > 0,
      ignoredItems: ignored,
    );
  }

  static ComponentStanding _standing(
    AssessmentComponent component,
    double weight,
    List<Assessment>? items,
  ) {
    var obtained = 0.0;
    var outOf = 0.0;
    var markedItems = 0;
    for (final a in items ?? const <Assessment>[]) {
      final got = a.obtained;
      if (got == null) continue;
      obtained += got;
      outOf += a.total;
      markedItems++;
    }
    return ComponentStanding(
      component: component,
      weight: weight,
      obtained: obtained,
      outOf: outOf,
      markedItems: markedItems,
      items: items?.length ?? 0,
    );
  }
}
