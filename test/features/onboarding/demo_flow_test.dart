import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/safety_margin_strip.dart';

import '../../helpers/pump_app.dart';

void main() {
  testAppWidgets('first launch shows welcome with the unofficial notice', (
    tester,
    app,
  ) async {
    expect(find.text('Explore demo'), findsOneWidget);
    expect(find.text('Unofficial student project'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testAppWidgets('Explore demo seeds data, switches mode and opens Home', (
    tester,
    app,
  ) async {
    await tester.tap(find.text('Explore demo'));
    await tester.pumpAndSettle();

    expect(app.settingsStore.read().dataMode, DataMode.demo);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Hello, Demo Student'), findsOneWidget);
    expect(find.text('Demo'), findsOneWidget);
    expect(find.byType(SafetyMarginStrip), findsWidgets);
    expect(tester.takeException(), isNull);

    // Personal data was not touched.
    final personal = app.databases[DataMode.personal]!;
    expect(await personal.select(personal.courses).get(), isEmpty);
  });

  testAppWidgets(
    'a returning student goes straight to Home',
    settings: const AppSettings(dataMode: DataMode.personal),
    (tester, app) async {
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(
        find.text('Add your courses to see your next class here.'),
        findsOneWidget,
      );
    },
  );

  testAppWidgets(
    'tablet width uses a navigation rail',
    settings: const AppSettings(dataMode: DataMode.personal),
    size: const Size(1024, 768),
    (tester, app) async {
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    },
  );
}
