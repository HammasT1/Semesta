import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/settings/app_settings.dart';

import '../../helpers/pump_app.dart';

Future<void> openCourses(WidgetTester tester) async {
  await tester.tap(find.text('More'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Courses'));
  await tester.pumpAndSettle();
}

void main() {
  testAppWidgets('add, edit and delete a course', settings: personalSettings, (
    tester,
    app,
  ) async {
    await openCourses(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Add course'));
    await tester.pumpAndSettle();

    // Validation.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsNWidgets(2));

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Course code'),
      'cs-303',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Course title'),
      'Operating Systems',
    );
    await tester.tap(find.text('0').last); // lab credits
    await tester.pumpAndSettle();
    await tester.tap(find.text('1').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('cs-303 · Operating Systems'), findsOneWidget);
    expect(
      find.textContaining('3+1 credit hours · Theory + lab'),
      findsOneWidget,
    );

    await tester.tap(find.text('cs-303 · Operating Systems'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'cs-303'),
      'CS-303',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('CS-303 · Operating Systems'), findsOneWidget);

    await tester.tap(find.text('CS-303 · Operating Systems'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete CS-303?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No courses yet'), findsOneWidget);

    final db = app.databases[DataMode.personal]!;
    expect(await tester.runAsync(() => db.select(db.courses).get()), isEmpty);
  });

  testAppWidgets(
    'a course needs at least one credit hour',
    settings: personalSettings,
    (tester, app) async {
      await openCourses(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Add course'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3').first); // theory credits
      await tester.pumpAndSettle();
      await tester.tap(find.text('0').last);
      await tester.pumpAndSettle();
      expect(
        find.text('A course needs at least one credit hour.'),
        findsOneWidget,
      );
      final save = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Save'),
      );
      expect(save.onPressed, isNull);
    },
  );
}
