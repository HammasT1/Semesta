import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/time/formatters.dart';

void main() {
  test('calendarDaysBetween ignores time of day', () {
    expect(
      calendarDaysBetween(
        DateTime(2026, 10, 14, 23, 59),
        DateTime(2026, 10, 15, 0, 1),
      ),
      1,
    );
    expect(
      calendarDaysBetween(
        DateTime(2026, 10, 14, 0, 1),
        DateTime(2026, 10, 14, 23),
      ),
      0,
    );
    expect(
      calendarDaysBetween(DateTime(2026, 10, 14), DateTime(2026, 10, 12)),
      -2,
    );
    expect(calendarDaysBetween(DateTime(2026, 12, 31), DateTime(2027)), 1);
  });
}
