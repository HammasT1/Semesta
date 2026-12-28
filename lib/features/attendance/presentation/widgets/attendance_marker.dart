import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/attendance/presentation/attendance_ui.dart';

/// One-tap Present / Absent / Cancelled. Each choice has its own icon and
/// word; the chosen one is also tinted and bold, and reported as selected
/// to screen readers.
class AttendanceMarker extends StatelessWidget {
  const AttendanceMarker({required this.onSelected, this.selected, super.key});

  /// The current mark, or `null` if the class is not marked.
  final AttendanceStatus? selected;

  /// `null` disables the choices (e.g. while saving).
  final ValueChanged<AttendanceStatus>? onSelected;

  @override
  Widget build(BuildContext context) {
    final onSelected = this.onSelected;
    // Wrap: at large text sizes the choices flow onto a second line.
    return Wrap(
      spacing: Spacing.sm,
      runSpacing: Spacing.xs,
      children: [
        for (final status in AttendanceStatus.values)
          _choice(context, status, onSelected),
      ],
    );
  }

  Widget _choice(
    BuildContext context,
    AttendanceStatus status,
    ValueChanged<AttendanceStatus>? onSelected,
  ) {
    final isSelected = status == selected;
    final tone = context.status.of(status.level);
    final foreground = isSelected ? tone.onContainer : null;
    return ChoiceChip(
      showCheckmark: false,
      avatar: Icon(status.icon, size: IconSizes.sm, color: foreground),
      label: Text(status.label(context)),
      labelStyle: isSelected
          ? context.text.labelLarge?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            )
          : null,
      selected: isSelected,
      selectedColor: tone.container,
      side: isSelected ? BorderSide(color: tone.foreground) : null,
      onSelected: onSelected == null ? null : (_) => onSelected(status),
    );
  }
}
