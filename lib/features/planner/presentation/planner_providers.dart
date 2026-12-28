import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/planner/data/drift_assessment_repository.dart';
import 'package:taxila_one/features/planner/data/drift_planner_prefs_repository.dart';
import 'package:taxila_one/features/planner/domain/assessment.dart';
import 'package:taxila_one/features/planner/domain/grade_planner.dart';
import 'package:taxila_one/features/planner/domain/planner_prefs.dart';
import 'package:taxila_one/features/planner/domain/semester_forecast.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/results/presentation/results_providers.dart';

part 'planner_providers.g.dart';

@riverpod
Stream<List<Assessment>> assessments(Ref ref) =>
    ref.watch(assessmentRepositoryProvider).watchAll();

@riverpod
Stream<PlannerPrefs> plannerPrefs(Ref ref) =>
    ref.watch(plannerPrefsRepositoryProvider).watch();

typedef CoursePlanItem = ({
  Course course,
  CoursePlan plan,
  List<Assessment> marks,

  /// The grade the marks point to, or `null` before any marks.
  String? gradeFromMarks,

  /// The student's own pick, if they made one in the current scale.
  String? chosenGrade,
});

extension CoursePlanItemX on CoursePlanItem {
  /// The grade used for the forecast.
  String? get expectedGrade => chosenGrade ?? gradeFromMarks;
}

@riverpod
Future<List<CoursePlanItem>> coursePlans(Ref ref) async {
  final courses = await ref.watch(coursesProvider.future);
  final assessments = await ref.watch(assessmentsProvider.future);
  final policy = await ref.watch(academicPolicyProvider.future);
  final prefs = await ref.watch(plannerPrefsProvider.future);
  final byCourse = <int, List<Assessment>>{};
  for (final a in assessments) {
    byCourse.putIfAbsent(a.courseId, () => []).add(a);
  }
  return [
    for (final course in courses)
      () {
        final marks = byCourse[course.id] ?? const <Assessment>[];
        final plan = GradePlanner.plan(
          kind: course.kind,
          policy: policy,
          assessments: marks,
        );
        final projected = plan.projectedPercent;
        final chosen = prefs.expectedGrades[course.id];
        return (
          course: course,
          plan: plan,
          marks: marks,
          gradeFromMarks: projected == null
              ? null
              : policy.gradeFor(projected).letter,
          // A pick from an older grade scale no longer applies.
          chosenGrade: chosen != null && policy.pointsFor(chosen) != null
              ? chosen
              : null,
        );
      }(),
  ];
}

typedef PlannerOverview = ({
  List<CoursePlanItem> courses,
  SemesterForecast forecast,
  double? targetCgpa,

  /// `null` without a target, or without current credits.
  TargetOutcome? target,
  AcademicPolicy policy,
});

@riverpod
Future<PlannerOverview> plannerOverview(Ref ref) async {
  final courses = await ref.watch(coursePlansProvider.future);
  final past = await ref.watch(semesterResultsProvider.future);
  final policy = await ref.watch(academicPolicyProvider.future);
  final prefs = await ref.watch(plannerPrefsProvider.future);
  final targetCgpa = prefs.targetCgpa;
  return (
    courses: courses,
    policy: policy,
    targetCgpa: targetCgpa,
    forecast: SemesterPlanner.forecast(
      past: past,
      planned: [
        for (final c in courses)
          if (c.expectedGrade case final grade?)
            (code: c.course.code, credits: c.course.creditHours, grade: grade),
      ],
      policy: policy,
    ),
    target: targetCgpa == null
        ? null
        : SemesterPlanner.target(
            targetCgpa: targetCgpa,
            past: past,
            current: [
              for (final c in courses)
                (code: c.course.code, credits: c.course.creditHours),
            ],
            policy: policy,
          ),
  );
}

typedef CoursePlanDetail = ({CoursePlanItem item, AcademicPolicy policy});

/// One course's plan, or `null` if the course does not exist.
@riverpod
Future<CoursePlanDetail?> coursePlanDetail(Ref ref, int courseId) async {
  final items = await ref.watch(coursePlansProvider.future);
  final policy = await ref.watch(academicPolicyProvider.future);
  for (final item in items) {
    if (item.course.id == courseId) return (item: item, policy: policy);
  }
  return null;
}
