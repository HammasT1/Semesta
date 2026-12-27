import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/attendance/domain/attendance_calculator.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/safety_margin_strip.dart';

import '../../../helpers/pump_app.dart';

AttendanceOutlook outlook(int p, int t, {int threshold = 75}) =>
    AttendanceCalculator.outlook(
      AttendanceTally(attended: p, held: t),
      thresholdPercent: threshold,
      watchBuffer: 1,
    );

void main() {
  final cases = {
    'safe': outlook(30, 36),
    'watch': outlook(3, 4),
    'at risk': outlook(20, 30),
    'deep deficit': outlook(2, 40),
    'no classes': outlook(0, 0),
    'unrecoverable': outlook(9, 10, threshold: 100),
  };

  testWidgets('says the margin in words, not only color', (tester) async {
    await pumpThemed(
      tester,
      SafetyMarginStrip(outlook: cases['safe']!, courseLabel: 'CS-303 OS'),
    );
    expect(find.text('Can miss 4 classes'), findsOneWidget);
    expect(find.text('Safe'), findsOneWidget);
    expect(find.text('83.3%'), findsOneWidget);
    expect(find.text('Min 75%'), findsOneWidget);

    await pumpThemed(
      tester,
      SafetyMarginStrip(outlook: cases['at risk']!, courseLabel: 'CS-303 OS'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Attend the next 10 classes'), findsOneWidget);
    expect(find.text('At risk'), findsOneWidget);
  });

  testWidgets('gives screen readers one complete sentence', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpThemed(
      tester,
      SafetyMarginStrip(outlook: cases['safe']!, courseLabel: 'CS-303 OS'),
    );
    expect(
      find.bySemanticsLabel(
        'CS-303 OS. Safe. Attendance 83.3 percent, 30 of 36 classes. '
        'Can miss 4 classes. Minimum is 75 percent.',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  for (final dense in [false, true]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'no overflow at 360dp and 200% text (dense=$dense, $brightness)',
        (tester) async {
          useSurface(tester);
          await pumpThemed(
            tester,
            ListView(
              children: [
                for (final MapEntry(:key, :value) in cases.entries)
                  SafetyMarginStrip(
                    outlook: value,
                    courseLabel: key,
                    dense: dense,
                  ),
              ],
            ),
            textScale: 2,
            brightness: brightness,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final reduced in [false, true]) {
    testWidgets('margin change animates unless reduced motion ($reduced)', (
      tester,
    ) async {
      Widget strip(AttendanceOutlook o) => Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: SafetyMarginStrip(outlook: o, courseLabel: 'x'),
        ),
      );
      // Baseline: re-pumping the same outlook starts no strip animation.
      await pumpThemed(tester, strip(cases['safe']!));
      await tester.pumpAndSettle();
      await pumpThemed(tester, strip(cases['safe']!));
      await tester.pump();
      final baseline = tester.binding.transientCallbackCount;
      await tester.pumpAndSettle();

      await pumpThemed(tester, strip(cases['at risk']!));
      await tester.pump();
      final changed = tester.binding.transientCallbackCount;
      expect(changed > baseline, !reduced);
      await tester.pumpAndSettle();
    });
  }
}
