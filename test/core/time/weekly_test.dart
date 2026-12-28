import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/time/weekly.dart';

void main() {
  // 2026-10-14 is a Wednesday.
  final wednesday10 = DateTime(2026, 10, 14, 10);

  test('later today', () {
    expect(
      nextWeekly(
        wednesday10,
        weekday: DateTime.wednesday,
        minuteOfDay: 11 * 60,
      ),
      DateTime(2026, 10, 14, 11),
    );
  });

  test('exactly now counts as now', () {
    expect(
      nextWeekly(
        wednesday10,
        weekday: DateTime.wednesday,
        minuteOfDay: 10 * 60,
      ),
      wednesday10,
    );
  });

  test('earlier today moves to next week', () {
    expect(
      nextWeekly(wednesday10, weekday: DateTime.wednesday, minuteOfDay: 9 * 60),
      DateTime(2026, 10, 21, 9),
    );
  });

  test('another day this week, and across a month end', () {
    expect(
      nextWeekly(wednesday10, weekday: DateTime.friday, minuteOfDay: 8 * 60),
      DateTime(2026, 10, 16, 8),
    );
    expect(
      nextWeekly(
        DateTime(2026, 10, 30, 12), // Friday
        weekday: DateTime.monday,
        minuteOfDay: 8 * 60,
      ),
      DateTime(2026, 11, 2, 8),
    );
  });
}
