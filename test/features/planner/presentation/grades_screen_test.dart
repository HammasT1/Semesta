import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/results/data/drift_results_repository.dart';
import 'package:taxila_one/features/results/domain/gpa_calculator.dart';
import 'package:taxila_one/features/results/presentation/widgets/gpa_trend_chart.dart';

import '../../../helpers/pump_app.dart';

AppDatabase personalDb(TestApp app) => app.databases[DataMode.personal]!;

/// A theory course (quizzes 10, assignments 10, mid 20, final 60) with
/// 30 of 40 non-final points, and two past results averaging 3.00.
Future<void> seedPlanner(TestApp app) async {
  final db = personalDb(app);
  final courseId = await db
      .into(db.courses)
      .insert(
        CoursesCompanion.insert(
          code: 'CS-1',
          title: 'Alpha',
          theoryCredits: 3,
          labCredits: 0,
          semester: 2,
        ),
      );
  for (final (component, title, total, obtained) in [
    (AssessmentComponent.quiz, 'Quiz 1', 10.0, 8.0),
    (AssessmentComponent.quiz, 'Quiz 2', 10.0, 6.0),
    (AssessmentComponent.assignment, 'Assignment 1', 20.0, 18.0),
    (AssessmentComponent.mid, 'Mid term', 30.0, 21.0),
    (AssessmentComponent.finalExam, 'Final exam', 60.0, null),
  ]) {
    await db
        .into(db.assessments)
        .insert(
          AssessmentsCompanion.insert(
            courseId: courseId,
            component: component,
            title: title,
            total: total,
            obtained: Value(obtained),
          ),
        );
  }
  for (final (code, grade) in [('X-1', 'A'), ('Y-1', 'C')]) {
    await db
        .into(db.semesterResults)
        .insert(
          SemesterResultsCompanion.insert(
            semester: 1,
            courseCode: code,
            courseTitle: 'Past $code',
            creditHours: 3,
            grade: grade,
          ),
        );
  }
}

Future<void> openGrades(WidgetTester tester, {bool planner = false}) async {
  await tester.tap(find.text('Grades').last);
  await tester.pumpAndSettle();
  if (planner) {
    await tester.tap(find.text('Planner'));
    await tester.pumpAndSettle();
  }
}

void pushRoute(WidgetTester tester, String route) =>
    unawaited(tester.element(find.byType(Scaffold).first).push<void>(route));

/// The page's main scroll view: the last one that can be touched (tab
/// views and chip rows have their own).
Finder mainScrollable() => find.byType(Scrollable).hitTestable().last;

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: mainScrollable());
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> pickDropdown(
  WidgetTester tester,
  String label,
  String option,
) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

void main() {
  testAppWidgets(
    'demo results show CGPA, trend and repeats',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      await openGrades(tester);
      final db = app.databases[DataMode.demo]!;
      final rows = await tester.runAsync(
        () => db.select(db.semesterResults).get(),
      );
      final summary = GpaCalculator.summarize([
        for (final r in rows!) DriftResultsRepository.toEntity(r),
      ], AcademicPolicy.ugProspectus);
      expect(find.text(summary.cgpa!.toStringAsFixed(2)), findsOneWidget);
      expect(find.byType(GpaTrendChart), findsOneWidget);

      await scrollTo(tester, find.text('Replaced by a later attempt'));
      expect(find.text('Replaced by a later attempt'), findsOneWidget);
    },
  );

  testAppWidgets('add, edit and delete a result', settings: personalSettings, (
    tester,
    app,
  ) async {
    await openGrades(tester);
    expect(find.text('No results yet'), findsOneWidget);
    await tester.tap(find.text('Add result'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Course code'),
      'MA-101',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Course title'),
      'Calculus',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget, reason: 'grade missing');

    await pickDropdown(tester, 'Grade', 'B+');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Semester 1'), findsOneWidget);
    expect(find.text('3.30'), findsOneWidget);
    expect(find.text('SGPA 3.30 · 3 credit hours'), findsOneWidget);

    await tester.tap(find.text('MA-101 · Calculus'));
    await tester.pumpAndSettle();
    await pickDropdown(tester, 'B+', 'A');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('4.00'), findsOneWidget);

    await tester.tap(find.text('MA-101 · Calculus'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No results yet'), findsOneWidget);
  });

  testAppWidgets(
    'planner: marks give a heading, final needs and a forecast',
    settings: personalSettings,
    seed: seedPlanner,
    (tester, app) async {
      await openGrades(tester, planner: true);
      expect(find.text('Heading for B · 75%'), findsOneWidget);
      expect(find.text('3.00'), findsNWidgets(2), reason: 'SGPA and CGPA');

      await tester.tap(find.text('CS-1 · Alpha'));
      await tester.pumpAndSettle();
      expect(find.text('Quizzes  10% of total'), findsOneWidget);
      expect(find.text('14 of 20 · 70%'), findsOneWidget);
      expect(find.text('100% in the final'), findsOneWidget, reason: 'A');
      expect(find.text('91.7% in the final'), findsOneWidget, reason: 'A-');
      expect(find.text('33.4% in the final'), findsOneWidget, reason: 'D');
      expect(find.text('Estimate, confirm with your department'), findsWidgets);

      await scrollTo(tester, find.widgetWithText(ChoiceChip, 'A-'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'A-'));
      await tester.pumpAndSettle();
      expect(find.text('Use my marks'), findsOneWidget);
      expect(find.text('From your marks: B'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('3.70'), findsOneWidget);
      expect(find.text('3.23'), findsOneWidget);
    },
  );

  testAppWidgets(
    'target CGPA: reachable, impossible and already met',
    settings: personalSettings,
    seed: seedPlanner,
    (tester, app) async {
      await openGrades(tester, planner: true);
      final field = find.widgetWithText(TextFormField, 'Target CGPA');

      await tester.enterText(field, '3.2');
      await tester.tap(find.text('Set target'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Aim for an SGPA of 3.60 this semester, about A- in every course.',
        ),
        findsOneWidget,
      );
      expect(find.text('Reachable'), findsOneWidget);

      await tester.enterText(field, '3.5');
      await tester.tap(find.text('Set target'));
      await tester.pumpAndSettle();
      expect(find.text('Out of reach'), findsOneWidget);
      expect(
        find.text(
          'Not reachable this semester. '
          'Even top grades in every course give 3.33.',
        ),
        findsOneWidget,
      );

      await tester.enterText(field, '2');
      await tester.tap(find.text('Set target'));
      await tester.pumpAndSettle();
      expect(find.text('Already met'), findsOneWidget);

      await tester.enterText(field, '5');
      await tester.tap(find.text('Set target'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a CGPA from 0 to 4.00'), findsOneWidget);

      await tester.tap(find.text('Clear target'));
      await tester.pumpAndSettle();
      expect(find.text('Already met'), findsNothing);
    },
  );

  testAppWidgets(
    'marks: add, edit, delete and undo update the plan',
    settings: personalSettings,
    seed: seedPlanner,
    (tester, app) async {
      pushRoute(tester, Routes.gradesCourse(1));
      await tester.pumpAndSettle();

      // Mark the final: 48 of 60 settles the course at 78%.
      final finalExam = find.widgetWithText(ListTile, 'Final exam');
      await scrollTo(tester, finalExam);
      await tester.tap(finalExam);
      await tester.pumpAndSettle();
      expect(find.text('Edit marks'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Obtained'),
        '61',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('From 0 to 60'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Obtained'),
        '48',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Course total 78%, grade B'),
        -200,
        scrollable: mainScrollable(),
      );
      expect(find.text('Course total 78%, grade B'), findsOneWidget);

      // Add a quiz with no marks yet: the plan is unchanged.
      final add = find.text('Add marks').first;
      await scrollTo(tester, add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Quiz 3',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Out of'),
        '10',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final quiz3 = find.text('Quiz 3');
      await scrollTo(tester, quiz3);
      expect(find.text('Not marked'), findsOneWidget);

      await tester.tap(quiz3);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Quiz 3'), findsNothing);
      expect(find.text('Marks deleted'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Quiz 3'), findsOneWidget);
    },
  );

  testAppWidgets(
    'unknown course and result show not found',
    settings: personalSettings,
    (tester, app) async {
      pushRoute(tester, Routes.gradesCourse(999));
      await tester.pumpAndSettle();
      expect(find.text('This item no longer exists.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      pushRoute(tester, Routes.resultEdit(999));
      await tester.pumpAndSettle();
      expect(find.text('This item no longer exists.'), findsOneWidget);
    },
  );

  for (final (name, size) in [
    ('phone at 200% text', phoneSize),
    ('tablet', const Size(1000, 800)),
  ]) {
    testAppWidgets(
      'demo grades lay out without overflow: $name',
      settings: demoSettings,
      seed: seedDemo,
      size: size,
      (tester, app) async {
        if (size == phoneSize) {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpAndSettle();
        }
        await openGrades(tester);
        await tester.drag(mainScrollable(), const Offset(0, -4000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'results');

        await tester.tap(find.text('Planner'));
        await tester.pumpAndSettle();
        await tester.drag(mainScrollable(), const Offset(0, -4000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'planner');

        pushRoute(tester, Routes.gradesCourse(2));
        await tester.pumpAndSettle();
        await tester.drag(mainScrollable(), const Offset(0, -4000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'course plan');

        await scrollTo(tester, find.widgetWithText(ListTile, 'Lab work'));
        await tester.tap(find.widgetWithText(ListTile, 'Lab work'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'mark sheet');
      },
    );
  }
}
