import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';

part 'attendance_calculator.freezed.dart';

enum AttendanceStanding {
  /// No class held yet.
  noClasses,

  /// Above the minimum with more than the watch buffer to spare.
  safe,

  /// At or above the minimum, but the margin is within the watch buffer.
  watch,

  /// Below the minimum; can recover by attending the next classes.
  atRisk,

  /// Below a 100% minimum: no number of classes can bring it back.
  unrecoverable,
}

@freezed
abstract class AttendanceOutlook with _$AttendanceOutlook {
  const factory AttendanceOutlook({
    required AttendanceTally tally,
    required int thresholdPercent,
    required AttendanceStanding standing,

    /// Classes that can be missed in a row while staying at or above the
    /// minimum. Zero when below it.
    required int canMiss,

    /// Classes that must be attended in a row to reach the minimum, or
    /// `null` if that is impossible. Zero when already at or above it.
    required int? mustAttend,
  }) = _AttendanceOutlook;

  const AttendanceOutlook._();

  double? get percent => tally.percent;
}

/// Attendance arithmetic for any minimum percentage `a` (as a whole
/// number, 1-100), using P = classes attended and T = classes held.
///
/// Can miss k:   the largest k with 100P >= a(T + k)
///               k = floor((100P - aT) / a)
/// Must attend m: the smallest m with 100(P + m) >= a(T + m)
///               m = ceil((aT - 100P) / (100 - a))
///
/// At a = 75 these reduce to floor((4P - 3T) / 3) and 3T - 4P. Everything
/// is integer arithmetic, so there are no rounding surprises at the
/// boundary.
abstract final class AttendanceCalculator {
  static int canMiss({
    required int attended,
    required int held,
    required int thresholdPercent,
  }) {
    _check(attended, held, thresholdPercent);
    final slack = 100 * attended - thresholdPercent * held;
    if (slack <= 0) return 0;
    return slack ~/ thresholdPercent;
  }

  /// `null` when the minimum is 100% and a class has already been missed.
  static int? mustAttend({
    required int attended,
    required int held,
    required int thresholdPercent,
  }) {
    _check(attended, held, thresholdPercent);
    final deficit = thresholdPercent * held - 100 * attended;
    if (deficit <= 0) return 0;
    final gainPerClass = 100 - thresholdPercent;
    if (gainPerClass == 0) return null;
    return (deficit + gainPerClass - 1) ~/ gainPerClass;
  }

  static AttendanceOutlook outlook(
    AttendanceTally tally, {
    required int thresholdPercent,
    required int watchBuffer,
  }) {
    final miss = canMiss(
      attended: tally.attended,
      held: tally.held,
      thresholdPercent: thresholdPercent,
    );
    final attend = mustAttend(
      attended: tally.attended,
      held: tally.held,
      thresholdPercent: thresholdPercent,
    );
    final AttendanceStanding standing;
    if (tally.held == 0) {
      standing = AttendanceStanding.noClasses;
    } else if (attend == null) {
      standing = AttendanceStanding.unrecoverable;
    } else if (attend > 0) {
      standing = AttendanceStanding.atRisk;
    } else if (miss <= watchBuffer) {
      standing = AttendanceStanding.watch;
    } else {
      standing = AttendanceStanding.safe;
    }
    return AttendanceOutlook(
      tally: tally,
      thresholdPercent: thresholdPercent,
      standing: standing,
      canMiss: miss,
      mustAttend: attend,
    );
  }

  /// The outlook after [attend] more classes attended and [miss] more
  /// missed, for the what-if simulator. Order does not matter for the
  /// resulting percentage, so only the counts are needed.
  static AttendanceOutlook whatIf(
    AttendanceTally tally, {
    required int attend,
    required int miss,
    required int thresholdPercent,
    required int watchBuffer,
  }) {
    if (attend < 0 || miss < 0) {
      throw ArgumentError('Negative what-if: attend=$attend, miss=$miss');
    }
    return outlook(
      tally.plus(present: attend, absent: miss),
      thresholdPercent: thresholdPercent,
      watchBuffer: watchBuffer,
    );
  }

  static void _check(int attended, int held, int thresholdPercent) {
    if (attended < 0 || held < 0 || attended > held) {
      throw ArgumentError('Invalid tally: attended=$attended, held=$held');
    }
    if (thresholdPercent < 1 || thresholdPercent > 100) {
      throw ArgumentError.value(thresholdPercent, 'thresholdPercent');
    }
  }
}
