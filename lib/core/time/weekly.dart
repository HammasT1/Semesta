/// The next moment (at or after [now]) that falls on ISO [weekday] at
/// [minuteOfDay]. Works on wall-clock fields only, so it is correct for
/// any time zone without daylight saving, such as Asia/Karachi.
DateTime nextWeekly(
  DateTime now, {
  required int weekday,
  required int minuteOfDay,
}) {
  final daysAhead = (weekday - now.weekday) % 7;
  var candidate = DateTime(
    now.year,
    now.month,
    now.day + daysAhead,
    minuteOfDay ~/ 60,
    minuteOfDay % 60,
  );
  if (candidate.isBefore(now)) {
    candidate = DateTime(
      candidate.year,
      candidate.month,
      candidate.day + 7,
      candidate.hour,
      candidate.minute,
    );
  }
  return candidate;
}
