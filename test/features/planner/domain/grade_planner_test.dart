import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/planner/domain/assessment.dart';
import 'package:taxila_one/features/planner/domain/grade_planner.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';

const AcademicPolicy policy = AcademicPolicy.ugProspectus;

Assessment mark(
  AssessmentComponent component,
  double total, [
  double? obtained,
]) => Assessment(
  id: 0,
  courseId: 1,
  component: component,
  title: component.name,
  total: total,
  obtained: obtained,
);

CoursePlan plan(CourseKind kind, List<Assessment> marks) =>
    GradePlanner.plan(kind: kind, policy: policy, assessments: marks);

GradeBand band(String letter) =>
    policy.gradeBands.firstWhere((b) => b.letter == letter);

double? needed(CoursePlan p, String letter) =>
    switch (p.needFor(band(letter))) {
      FinalNeeded(:final percent) => percent,
      _ => null,
    };

void main() {
  // Theory weights: quizzes 10, assignments 10, mid 20, final 60.
  final theory = [
    mark(AssessmentComponent.quiz, 10, 8),
    mark(AssessmentComponent.quiz, 10, 6),
    mark(AssessmentComponent.quiz, 10), // not marked yet: left out
    mark(AssessmentComponent.assignment, 20, 18),
    mark(AssessmentComponent.mid, 30, 21),
    mark(AssessmentComponent.finalExam, 60),
  ];

  test('weighs each component by its marked average', () {
    final p = plan(CourseKind.theory, theory);
    // 10 x 0.7 + 10 x 0.9 + 20 x 0.7 = 30 of the 40 non-final points.
    expect(p.earned, closeTo(30, 1e-9));
    expect(p.finalWeight, 60);
    expect(p.assumed, isFalse);
    final quizzes = p.components.first;
    expect(quizzes.markedItems, 2);
    expect(quizzes.items, 3);
    expect(quizzes.fraction, closeTo(0.7, 1e-9));
  });

  test('final needed per grade: (bound - earned) / final weight', () {
    final p = plan(CourseKind.theory, theory);
    expect(needed(p, 'A'), closeTo(100, 1e-9), reason: 'exactly full marks');
    expect(needed(p, 'A-'), closeTo(91.667, 1e-3));
    expect(needed(p, 'D'), closeTo(33.333, 1e-3));
  });

  test('projection keeps the same pace in the final', () {
    final p = plan(CourseKind.theory, theory);
    // 30 of 40 = 75%, so 45 of 60 in the final: 75 total.
    expect(p.projectedPercent, closeTo(75, 1e-9));
    expect(policy.gradeFor(p.projectedPercent!).letter, 'B');
    expect(p.settledPercent, isNull);
  });

  test('an unmarked component takes the average of the marked ones', () {
    final p = plan(CourseKind.theory, [
      mark(AssessmentComponent.quiz, 10, 7),
      mark(AssessmentComponent.mid, 30, 21),
    ]);
    // Quizzes and mid at 70%; assignments assumed 70% too.
    expect(p.earned, closeTo(28, 1e-9));
    expect(p.assumed, isTrue);
  });

  test('secured and impossible', () {
    final strong = plan(CourseKind.theoryLab, [
      mark(AssessmentComponent.quiz, 10, 10),
      mark(AssessmentComponent.assignment, 10, 10),
      mark(AssessmentComponent.mid, 10, 10),
      mark(AssessmentComponent.lab, 10, 10),
    ]);
    // 60 non-final points of 60; D needs 50.
    expect(strong.needFor(band('D')), isA<FinalSecured>());
    expect(needed(strong, 'A'), closeTo(75, 1e-9));

    final weak = plan(CourseKind.theory, [
      mark(AssessmentComponent.quiz, 10, 0),
      mark(AssessmentComponent.mid, 30, 0),
    ]);
    expect(weak.earned, 0);
    expect(weak.needFor(band('A')), isA<FinalImpossible>());
    expect(needed(weak, 'D'), closeTo(83.333, 1e-3));
  });

  test('nothing marked: no estimate', () {
    final p = plan(CourseKind.theory, [mark(AssessmentComponent.quiz, 10)]);
    expect(p.hasMarks, isFalse);
    expect(p.needFor(band('A')), isNull);
    expect(p.projectedPercent, isNull);
  });

  test('a marked final settles the course', () {
    final p = plan(CourseKind.theory, [
      ...theory.take(5),
      mark(AssessmentComponent.finalExam, 60, 48),
    ]);
    expect(p.settledPercent, closeTo(30 + 60 * 0.8, 1e-9));
    expect(p.needFor(band('A')), isNull);
  });

  test('lab-only courses have no final and settle from lab marks', () {
    final p = plan(CourseKind.lab, [
      mark(AssessmentComponent.lab, 50, 40),
      mark(AssessmentComponent.lab, 50),
    ]);
    expect(p.finalWeight, 0);
    expect(p.settledPercent, closeTo(80, 1e-9));
    expect(p.needFor(band('A')), isNull);
  });

  test('marks in components the course kind does not weigh are ignored', () {
    final p = plan(CourseKind.theory, [
      ...theory,
      mark(AssessmentComponent.lab, 50, 10),
    ]);
    expect(p.ignoredItems, 1);
    expect(p.earned, closeTo(30, 1e-9));
    expect(
      p.components.map((c) => c.component),
      isNot(contains(AssessmentComponent.lab)),
    );
  });

  test('a policy where the final is everything plans from zero', () {
    final finalOnly = policy.copyWith(
      theoryWeights: const ComponentWeights(finalExam: 100),
    );
    final p = GradePlanner.plan(
      kind: CourseKind.theory,
      policy: finalOnly,
      assessments: const [],
    );
    expect(p.earned, 0);
    expect(switch (p.needFor(band('B'))) {
      FinalNeeded(:final percent) => percent,
      _ => null,
    }, 75);
  });
}
