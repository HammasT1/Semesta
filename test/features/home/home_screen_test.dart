import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/safety_margin_strip.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_providers.dart';

import '../../helpers/fonts.dart';
import '../../helpers/pump_app.dart';

void main() {
  // Real fonts: "visible without scrolling" depends on real text widths.
  setUpAll(loadAppFonts);

  // testNow is Wednesday 10:30; the demo has SE-301 from 10:00 to 11:20.
  testAppWidgets(
    'answers next class, attendance and deadlines without scrolling',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      final navTop = tester.getRect(find.byType(NavigationBar)).top;
      bool visible(Finder f) => rectOf(tester, f).bottom <= navTop;

      // 3. What class is next, and where?
      expect(find.text('Happening now'), findsOneWidget);
      expect(
        find.text('SE-301 · Software Design and Architecture'),
        findsOneWidget,
      );
      expect(find.text('Room 101'), findsOneWidget);
      expect(find.text('Ends in 50 min'), findsOneWidget);
      expect(find.text('1 more class today'), findsOneWidget);
      expect(visible(find.text('Ends in 50 min')), isTrue);

      // 1. Am I safe on attendance?
      expect(find.byType(SafetyMarginStrip), findsNWidgets(2));
      expect(visible(find.byType(SafetyMarginStrip).last), isTrue);

      // 4. What is due, and when?
      expect(find.text('Due soon'), findsOneWidget);
      expect(find.text('Responsive portfolio page'), findsOneWidget);
      expect(find.text('CS-309 · Tomorrow, 11:59 PM'), findsOneWidget);
      expect(find.text('Quiz 3: CPU scheduling'), findsOneWidget);
      expect(find.text('Architecture document, draft 1'), findsOneWidget);
      expect(visible(find.text('Architecture document, draft 1')), isTrue);
    },
  );

  testAppWidgets(
    'shows the CGPA snapshot with repeats counted once',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      await tester.scrollUntilVisible(find.text('CGPA'), 200);
      expect(find.text('Good standing'), findsOneWidget);
      expect(find.textContaining('credit hours counted'), findsOneWidget);
    },
  );

  testAppWidgets(
    'no overflow at 200% text',
    settings: demoSettings,
    seed: seedDemo,
    (tester, app) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testAppWidgets(
    'a new personal user sees guiding empty states',
    settings: personalSettings,
    (tester, app) async {
      expect(
        find.text('Add your courses to see your next class here.'),
        findsOneWidget,
      );
      expect(find.text('Add course'), findsOneWidget);
      expect(find.text('Add courses to track attendance.'), findsOneWidget);
      expect(find.text('Nothing due. Enjoy the calm.'), findsOneWidget);
    },
  );

  testAppWidgets(
    'a failing section shows an inline error, the rest still works',
    settings: demoSettings,
    seed: seedDemo,
    overrides: [
      openDeadlinesProvider.overrideWith(
        (ref) => Stream.error(Exception('boom')),
      ),
    ],
    (tester, app) async {
      expect(find.text('An unexpected error occurred.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Happening now'), findsOneWidget);
    },
  );

  testAppWidgets(
    'tablet layout puts sections side by side',
    settings: demoSettings,
    seed: seedDemo,
    size: const Size(1024, 768),
    (tester, app) async {
      final nextClass = rectOf(tester, find.text('Happening now'));
      final cgpa = rectOf(tester, find.text('CGPA'));
      expect(cgpa.left, greaterThan(nextClass.right));
      expect(tester.takeException(), isNull);
    },
  );
}
