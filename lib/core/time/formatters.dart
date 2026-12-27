import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Locale-aware date and time text. Times follow the phone's 12/24-hour
/// setting.
extension TimeFormatting on BuildContext {
  String _locale() => Localizations.localeOf(this).toLanguageTag();

  String minuteOfDay(int minute) =>
      MaterialLocalizations.of(this).formatTimeOfDay(
        TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(this),
      );

  String timeOf(DateTime t) => minuteOfDay(t.hour * 60 + t.minute);

  String timeRange(int startMinute, int endMinute) =>
      l10n.timeRange(minuteOfDay(startMinute), minuteOfDay(endMinute));

  /// Full weekday name for an ISO weekday (1 = Monday).
  String weekdayName(int weekday) =>
      DateFormat.EEEE(_locale()).format(DateTime(2024, 1, weekday));

  /// Short weekday name for an ISO weekday (1 = Monday).
  String weekdayShort(int weekday) =>
      DateFormat.E(_locale()).format(DateTime(2024, 1, weekday));

  String longDate(DateTime d) => DateFormat.MMMMEEEEd(_locale()).format(d);

  String shortDate(DateTime d) => DateFormat.MMMd(_locale()).format(d);

  /// "12 min", "1 h 5 min".
  String duration(Duration d) {
    final minutes = d.inMinutes < 1 ? 1 : d.inMinutes;
    if (minutes < 60) return l10n.durationMinutes(minutes);
    return l10n.durationHoursMinutes(minutes ~/ 60, minutes % 60);
  }

  /// "Today, 11:59 PM", "Tomorrow, 8:30 AM", "Friday, 5:00 PM", "Nov 20".
  String relativeDay(DateTime target, DateTime now) {
    final days = calendarDaysBetween(now, target);
    final time = timeOf(target);
    if (days == 0) return l10n.relativeToday(time);
    if (days == 1) return l10n.relativeTomorrow(time);
    if (days == -1) return l10n.relativeYesterday(time);
    if (days > 1 && days < 7) {
      return l10n.relativeWeekday(weekdayName(target.weekday), time);
    }
    return shortDate(target);
  }
}

/// Whole calendar days from [from] to [to], ignoring the time of day.
int calendarDaysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
