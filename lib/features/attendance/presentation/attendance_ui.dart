import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/status_colors.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/attendance/domain/attendance_calculator.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Presentation mappings for attendance results, shared by every screen
/// that shows them.
extension AttendanceOutlookUi on AttendanceOutlook {
  StatusLevel get level => switch (standing) {
    AttendanceStanding.noClasses => StatusLevel.neutral,
    AttendanceStanding.safe => StatusLevel.safe,
    AttendanceStanding.watch => StatusLevel.watch,
    AttendanceStanding.atRisk ||
    AttendanceStanding.unrecoverable => StatusLevel.risk,
  };

  /// "Can miss 4 classes", "Attend the next 10 classes", etc.
  String advice(BuildContext context) {
    final l10n = context.l10n;
    final attend = mustAttend;
    return switch (standing) {
      AttendanceStanding.noClasses => l10n.marginNoClasses,
      AttendanceStanding.unrecoverable => l10n.marginUnrecoverable,
      AttendanceStanding.atRisk => l10n.marginMustAttend(attend ?? 0),
      AttendanceStanding.safe ||
      AttendanceStanding.watch => l10n.marginCanMiss(canMiss),
    };
  }

  /// Percentage with one decimal, or an em dash before any class.
  String percentText() {
    final p = percent;
    if (p == null) return '–';
    return p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toStringAsFixed(1);
  }
}

extension AttendanceStatusUi on AttendanceStatus {
  String label(BuildContext context) => switch (this) {
    AttendanceStatus.present => context.l10n.statusPresent,
    AttendanceStatus.absent => context.l10n.statusAbsent,
    AttendanceStatus.cancelled => context.l10n.statusCancelled,
  };

  /// Shape carries the meaning; color only repeats it.
  IconData get icon => switch (this) {
    AttendanceStatus.present => Icons.how_to_reg_outlined,
    AttendanceStatus.absent => Icons.person_off_outlined,
    AttendanceStatus.cancelled => Icons.event_busy_outlined,
  };

  StatusLevel get level => switch (this) {
    AttendanceStatus.present => StatusLevel.safe,
    AttendanceStatus.absent => StatusLevel.risk,
    AttendanceStatus.cancelled => StatusLevel.neutral,
  };
}
