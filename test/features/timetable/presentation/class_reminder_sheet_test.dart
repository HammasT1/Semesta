import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_app.dart';

Future<void> openSheet(WidgetTester tester) async {
  await tester.tap(find.text('Timetable'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Class reminders'));
  await tester.pumpAndSettle();
}

void main() {
  testAppWidgets(
    'turning reminders on asks permission and schedules them',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      await openSheet(tester);
      expect(
        find.text('Reminders follow Pakistan time (Asia/Karachi).'),
        findsOneWidget,
      );

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(app.notifications.permissionRequests, 1);
      expect(app.settingsStore.read().classReminders, isTrue);
      expect(find.text('15 weekly reminders set'), findsOneWidget);
      expect(app.notifications.scheduled, hasLength(15));

      await tester.tap(find.text('30 min'));
      await tester.pumpAndSettle();
      expect(app.settingsStore.read().classReminderLeadMinutes, 30);
      expect(
        app.notifications.scheduled.values.first.title,
        endsWith('in 30 min'),
      );

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(app.notifications.scheduled, isEmpty);
    },
  );

  testAppWidgets(
    'denied permission explains how to fix it, and retry works',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      app.notifications.grantOnRequest = false;
      await openSheet(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(find.textContaining('Notifications are blocked'), findsOneWidget);
      expect(app.notifications.scheduled, isEmpty);

      app.notifications.grantOnRequest = true;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('15 weekly reminders set'), findsOneWidget);
    },
  );

  testAppWidgets(
    'inexact timing is explained with a way to allow exact alarms',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      app.notifications
        ..permitted = true
        ..exact = false;
      await openSheet(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(
        find.text('Your phone may deliver reminders a few minutes late.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Allow exact timing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Allow exact timing'));
      await tester.pumpAndSettle();
      expect(app.notifications.exactRequests, 1);
    },
  );

  testAppWidgets(
    'no overflow at 200% text',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      app.notifications
        ..permitted = true
        ..exact = false;
      await openSheet(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(BottomSheet), findsOneWidget);
    },
  );
}
