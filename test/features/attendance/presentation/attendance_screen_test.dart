import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/safety_margin_strip.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

import '../../../helpers/pump_app.dart';

AppDatabase personalDb(TestApp app) => app.databases[DataMode.personal]!;

/// One course with a class today (testNow is a Wednesday) and, optionally,
/// past records.
Future<void> seedCourse(
  TestApp app, {
  List<AttendanceStatus> history = const [],
}) async {
  final db = personalDb(app);
  final courseId = await db
      .into(db.courses)
      .insert(
        CoursesCompanion.insert(
          code: 'CS-1',
          title: 'Alpha',
          theoryCredits: 3,
          labCredits: 0,
          semester: 1,
        ),
      );
  final slotId = await db
      .into(db.timetableSlots)
      .insert(
        TimetableSlotsCompanion.insert(
          courseId: courseId,
          weekday: DateTime.wednesday,
          startMinute: 9 * 60,
          endMinute: 10 * 60,
          room: 'R1',
          kind: SessionKind.theory,
        ),
      );
  for (final (i, status) in history.indexed) {
    await db
        .into(db.attendanceRecords)
        .insert(
          AttendanceRecordsCompanion.insert(
            courseId: courseId,
            date: DateTime(2026, 9, 2 + i * 7),
            status: status,
            slotId: Value(slotId),
          ),
        );
  }
}

Future<void> openAttendance(WidgetTester tester) async {
  await tester.tap(find.text('Attendance').last);
  await tester.pumpAndSettle();
}

Future<void> openCourse(WidgetTester tester) async {
  await openAttendance(tester);
  await tester.tap(find.text('Alpha'));
  await tester.pumpAndSettle();
}

ChoiceChip chip(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label).first);

/// Opens [route] above the current screen, as a deep link would.
void pushRoute(WidgetTester tester, String route) =>
    unawaited(tester.element(find.byType(Scaffold).first).push<void>(route));

Future<int> recordCount(TestApp app) async {
  final db = personalDb(app);
  return (await db.select(db.attendanceRecords).get()).length;
}

void main() {
  testAppWidgets(
    "marks today's class in one tap and can change it",
    settings: personalSettings,
    seed: seedCourse,
    (tester, app) async {
      await openAttendance(tester);
      expect(find.text('CS-1 · Alpha'), findsOneWidget);
      expect(chip(tester, 'Present').selected, isFalse);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Present'));
      await tester.pumpAndSettle();
      expect(chip(tester, 'Present').selected, isTrue);
      expect(find.text('1 of 1 attended'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Absent'));
      await tester.pumpAndSettle();
      expect(chip(tester, 'Absent').selected, isTrue);
      expect(chip(tester, 'Present').selected, isFalse);
      expect(find.text('0 of 1 attended'), findsOneWidget);
      expect(await tester.runAsync(() => recordCount(app)), 1);
    },
  );

  testAppWidgets(
    'no courses shows a way to add one',
    settings: personalSettings,
    (tester, app) async {
      await openAttendance(tester);
      expect(find.text('No courses yet'), findsOneWidget);
      await tester.tap(find.text('Add course'));
      await tester.pumpAndSettle();
      expect(find.text('Add course'), findsWidgets);
      expect(find.byType(TextFormField), findsWidgets);
    },
  );

  testAppWidgets(
    'what-if simulator projects the margin and resets',
    settings: personalSettings,
    seed: (app) => seedCourse(
      app,
      history: [
        AttendanceStatus.present,
        AttendanceStatus.present,
        AttendanceStatus.present,
        AttendanceStatus.absent,
      ],
    ),
    (tester, app) async {
      await openCourse(tester);
      expect(find.text('3 of 4 attended · 0 cancelled'), findsOneWidget);
      expect(
        find.text('Add classes to attend or miss to see the result.'),
        findsOneWidget,
      );

      final missMore = find.byTooltip('One more to Miss next');
      await tester.ensureVisible(missMore);
      await tester.tap(missMore);
      await tester.pumpAndSettle();
      expect(find.text('After attending 0 and missing 1: 60%'), findsOneWidget);
      expect(find.byType(SafetyMarginStrip), findsNWidgets(2));
      expect(find.text('Attend the next 3 classes'), findsOneWidget);

      final attendMore = find.byTooltip('One more to Attend next');
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(attendMore);
        await tester.tap(attendMore);
        await tester.pumpAndSettle();
      }
      expect(
        find.text('After attending 2 and missing 1: 71.4%'),
        findsOneWidget,
      );

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.byType(SafetyMarginStrip), findsOneWidget);
      expect(
        await tester.runAsync(() => recordCount(app)),
        4,
        reason: 'saved nothing',
      );
    },
  );

  testAppWidgets(
    'history: change a record, delete it and undo',
    settings: personalSettings,
    seed: (app) => seedCourse(
      app,
      history: [AttendanceStatus.present, AttendanceStatus.absent],
    ),
    (tester, app) async {
      await openCourse(tester);
      // Newest first: Sep 9 (absent) then Sep 2 (present).
      final newest = find.text('Wednesday, September 9');
      await tester.scrollUntilVisible(
        newest,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(newest);
      await tester.pumpAndSettle();
      expect(find.text('Class on Wednesday, September 9'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Present').last);
      await tester.pumpAndSettle();
      expect(find.text('2 of 2 attended · 0 cancelled'), findsOneWidget);

      await tester.ensureVisible(newest);
      await tester.tap(newest);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete record'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 1 attended · 0 cancelled'), findsOneWidget);
      expect(find.text('Record deleted'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 2 attended · 0 cancelled'), findsOneWidget);
      expect(await tester.runAsync(() => recordCount(app)), 2);
    },
  );

  testAppWidgets(
    'mark a class adds an extra record for today',
    settings: personalSettings,
    seed: seedCourse,
    (tester, app) async {
      await openCourse(tester);
      expect(find.text('Date: Today'), findsOneWidget);
      final cancelled = find.widgetWithText(ChoiceChip, 'Cancelled').first;
      await tester.ensureVisible(cancelled);
      await tester.tap(cancelled);
      await tester.pumpAndSettle();
      expect(find.text('Marked Cancelled on Oct 14'), findsOneWidget);
      expect(find.text('0 of 0 attended · 1 cancelled'), findsOneWidget);
    },
  );

  testAppWidgets(
    'an unknown course shows not found',
    settings: personalSettings,
    (tester, app) async {
      pushRoute(tester, Routes.attendanceCourse(999));
      await tester.pumpAndSettle();
      expect(find.text('This item no longer exists.'), findsOneWidget);
    },
  );

  testAppWidgets(
    'a Home attendance alert opens that course',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      final alert = find.ancestor(
        of: find.byType(SafetyMarginStrip).first,
        matching: find.byType(InkWell),
      );
      await tester.tap(alert.first);
      await tester.pumpAndSettle();
      expect(find.text('What if'), findsOneWidget);
      expect(find.text('Mark a class'), findsOneWidget);
    },
  );

  for (final (name, size) in [
    ('phone at 200% text', phoneSize),
    ('tablet', const Size(1000, 800)),
  ]) {
    testAppWidgets(
      'demo screens lay out without overflow: $name',
      settings: demoSettings,
      seed: seedDemo,
      size: size,
      (tester, app) async {
        if (size == phoneSize) {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpAndSettle();
        }
        await openAttendance(tester);
        expect(tester.takeException(), isNull, reason: 'attendance tab');
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -3000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'attendance scrolled');

        pushRoute(tester, Routes.attendanceCourse(1));
        await tester.pumpAndSettle();
        expect(find.text('What if'), findsOneWidget);
        final more = find.byTooltip('One more to Miss next');
        await tester.ensureVisible(more);
        await tester.tap(more);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'course detail');
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -6000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
