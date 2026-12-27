import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';
import 'package:taxila_one/features/timetable/presentation/widgets/slot_card.dart';
import 'package:taxila_one/features/timetable/presentation/widgets/week_grid.dart';

import '../../../helpers/pump_app.dart';

Future<void> openTimetable(WidgetTester tester) async {
  await tester.tap(find.text('Timetable'));
  await tester.pumpAndSettle();
}

/// One course with a Monday 8:30-9:50 class in the personal database.
Future<void> seedOneClass(TestApp app) async {
  final db = app.databases[DataMode.personal]!;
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
  await db
      .into(db.courses)
      .insert(
        CoursesCompanion.insert(
          code: 'CS-2',
          title: 'Beta',
          theoryCredits: 3,
          labCredits: 0,
          semester: 1,
        ),
      );
  await db
      .into(db.timetableSlots)
      .insert(
        TimetableSlotsCompanion.insert(
          courseId: courseId,
          weekday: DateTime.monday,
          startMinute: 8 * 60 + 30,
          endMinute: 9 * 60 + 50,
          room: 'R1',
          kind: SessionKind.theory,
        ),
      );
}

void main() {
  testAppWidgets(
    "day view shows today's classes with the current one marked",
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      await openTimetable(tester);
      expect(find.byType(SlotCard), findsNWidgets(3)); // Wednesday
      expect(find.text('Now'), findsOneWidget);
      expect(find.text('Lab'), findsOneWidget); // Networks lab

      await tester.tap(find.text('Fri'));
      await tester.pumpAndSettle();
      expect(find.byType(SlotCard), findsNWidgets(3));
      expect(
        find.text('SE-307 · Software Quality Engineering'),
        findsOneWidget,
      );
      expect(find.text('Now'), findsNothing);
    },
  );

  testAppWidgets(
    'week view shows every class and opens one for editing',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      await openTimetable(tester);
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      expect(find.byType(WeekGrid), findsOneWidget);
      expect(find.text('SE-301'), findsNWidgets(2));

      await tester.tap(find.text('SE-301').first);
      await tester.pumpAndSettle();
      expect(find.text('Edit class'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    },
  );

  testAppWidgets(
    'adding an overlapping class warns, and saving anyway flags the clash',
    settings: personalSettings,
    seed: seedOneClass,
    (tester, app) async {
      await openTimetable(tester);
      await tester.tap(find.byTooltip('Add class'));
      await tester.pumpAndSettle();

      // Defaults: first course, Monday? No: the weekday passed in is today
      // (Wednesday), so pick Monday explicitly. 8:30-9:50 is the default.
      await tester.tap(find.text('Wednesday'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Monday').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('CS-1 · Alpha'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CS-2 · Beta').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Time clash'), findsOneWidget);
      expect(find.textContaining('CS-1, Mon'), findsOneWidget);

      await tester.tap(find.text('Save anyway'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('2 classes overlap other classes'),
        findsOneWidget,
      );
      await tester.tap(find.text('Mon'));
      await tester.pumpAndSettle();
      expect(find.text('Clashes with CS-2'), findsOneWidget);
      expect(find.text('Clashes with CS-1'), findsOneWidget);
    },
  );

  testAppWidgets(
    'empty timetable and no-course states guide the student',
    settings: personalSettings,
    (tester, app) async {
      await openTimetable(tester);
      expect(find.text('No courses yet'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Add course'), findsOneWidget);
    },
  );

  for (final view in ['Day', 'Week']) {
    testAppWidgets(
      '$view view has no overflow at 200% text',
      settings: demoSettings,
      seed: seedDemo,
      (tester, app) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openTimetable(tester);
        await tester.tap(find.text(view));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
