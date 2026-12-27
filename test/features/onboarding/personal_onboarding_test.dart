import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/settings/app_settings.dart';

import '../../helpers/pump_app.dart';

Future<void> fillProfile(WidgetTester tester, {String session = '2023'}) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Sara');
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Department'),
    'Software Engineering',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Session (intake year)'),
    session,
  );
}

void main() {
  testAppWidgets('Use my own data creates a personal profile', (
    tester,
    app,
  ) async {
    await tester.tap(find.text('Use my own data'));
    await tester.pumpAndSettle();
    expect(find.text('About you'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsNWidgets(2));
    expect(find.text('Enter a year from 2000 to 2026'), findsOneWidget);

    await fillProfile(tester, session: '2031');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a year from 2000 to 2026'), findsOneWidget);

    await fillProfile(tester);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(app.settingsStore.read().dataMode, DataMode.personal);
    expect(find.text('Hello, Sara'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    final demo = app.databases[DataMode.demo]!;
    expect(
      await tester.runAsync(() => demo.select(demo.profiles).get()),
      isEmpty,
    );
  });

  testAppWidgets(
    'from demo, switching to own data asks for a profile first',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use my own data'));
      await tester.pumpAndSettle();
      expect(find.text('About you'), findsOneWidget);

      await fillProfile(tester);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(app.settingsStore.read().dataMode, DataMode.personal);
      expect(find.text('Hello, Sara'), findsOneWidget);
      expect(find.text('Demo'), findsNothing);

      // Demo data is still there for later.
      final demo = app.databases[DataMode.demo]!;
      expect(
        await tester.runAsync(() => demo.select(demo.courses).get()),
        hasLength(6),
      );
    },
  );

  testAppWidgets(
    'personal user can explore the demo and come back',
    settings: personalSettings,
    seed: (app) async {
      final db = app.databases[DataMode.personal]!;
      await db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              id: const Value(1),
              name: 'Sara',
              department: 'Software Engineering',
              session: '2023',
              semester: 5,
            ),
          );
    },
    (tester, app) async {
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explore demo'));
      await tester.pumpAndSettle();
      expect(app.settingsStore.read().dataMode, DataMode.demo);

      await tester.tap(find.text('Use my own data'));
      await tester.pumpAndSettle();
      expect(app.settingsStore.read().dataMode, DataMode.personal);
      expect(find.text('Now showing your own data'), findsOneWidget);
    },
  );
}
