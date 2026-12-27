import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/presentation/course_ui.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Week at a glance: one column per day, classes as blocks on a time axis.
/// Overlapping classes share their column side by side and are outlined
/// with a warning icon.
class WeekGrid extends StatelessWidget {
  const WeekGrid({
    required this.slots,
    required this.courses,
    required this.clashes,
    required this.today,
    required this.onSlotTap,
    super.key,
  });

  final List<TimetableSlot> slots;
  final Map<int, Course> courses;
  final Map<int, List<int>> clashes;

  /// ISO weekday to highlight.
  final int today;
  final ValueChanged<TimetableSlot> onSlotTap;

  static const double _gutter = 48;
  static const double _baseHourHeight = 64;

  List<int> get _days {
    final weekend = slots.any((s) => s.weekday >= DateTime.saturday);
    return [
      for (var d = DateTime.monday; d <= DateTime.friday; d++) d,
      if (weekend) ...[DateTime.saturday, DateTime.sunday],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final days = _days;
    final firstHour = slots.isEmpty
        ? 8
        : math.min(8, slots.map((s) => s.startMinute).reduce(math.min) ~/ 60);
    final lastHour = slots.isEmpty
        ? 17
        : math.max(
            17,
            (slots.map((s) => s.endMinute).reduce(math.max) + 59) ~/ 60,
          );
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final hourHeight = _baseHourHeight * scale;
    final height = (lastHour - firstHour) * hourHeight;
    final colors = context.colors;

    return Column(
      children: [
        _DayHeader(days: days, today: today, gutter: _gutter),
        const Divider(height: 1),
        Expanded(
          child: SingleChildScrollView(
            child: SizedBox(
              height: height + Spacing.lg,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: _gutter,
                    child: Stack(
                      children: [
                        for (var h = firstHour; h < lastHour; h++)
                          Positioned(
                            top: (h - firstHour) * hourHeight,
                            left: 0,
                            right: Spacing.xs,
                            child: Text(
                              context.minuteOfDay(h * 60),
                              textAlign: TextAlign.end,
                              style: context.text.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  for (final day in days)
                    Expanded(
                      child: _DayColumn(
                        slots: slots.where((s) => s.weekday == day).toList(),
                        courses: courses,
                        clashes: clashes,
                        firstHour: firstHour,
                        hours: lastHour - firstHour,
                        hourHeight: hourHeight,
                        onSlotTap: onSlotTap,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({
    required this.days,
    required this.today,
    required this.gutter,
  });

  final List<int> days;
  final int today;
  final double gutter;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
    child: Row(
      children: [
        SizedBox(width: gutter),
        for (final day in days)
          Expanded(
            child: Semantics(
              label: day == today
                  ? context.l10n.timetableTodayLabel(context.weekdayName(day))
                  : context.weekdayName(day),
              excludeSemantics: true,
              child: Text(
                context.weekdayShort(day),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: day == today
                    ? context.text.labelLarge?.copyWith(
                        color: context.colors.primary,
                        decoration: TextDecoration.underline,
                        decorationThickness: Strokes.bold,
                      )
                    : context.text.labelLarge,
              ),
            ),
          ),
      ],
    ),
  );
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.slots,
    required this.courses,
    required this.clashes,
    required this.firstHour,
    required this.hours,
    required this.hourHeight,
    required this.onSlotTap,
  });

  final List<TimetableSlot> slots;
  final Map<int, Course> courses;
  final Map<int, List<int>> clashes;
  final int firstHour;
  final int hours;
  final double hourHeight;
  final ValueChanged<TimetableSlot> onSlotTap;

  /// Greedy lane assignment so overlapping classes sit side by side.
  (Map<int, int> lanes, int count) _lanes() {
    final sorted = [...slots]
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    final laneEnds = <int>[];
    final lanes = <int, int>{};
    for (final s in sorted) {
      var lane = laneEnds.indexWhere((end) => end <= s.startMinute);
      if (lane < 0) {
        lane = laneEnds.length;
        laneEnds.add(s.endMinute);
      } else {
        laneEnds[lane] = s.endMinute;
      }
      lanes[s.id] = lane;
    }
    return (lanes, math.max(1, laneEnds.length));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (lanes, laneCount) = _lanes();
    return LayoutBuilder(
      builder: (context, constraints) {
        final laneWidth = constraints.maxWidth / laneCount;
        return Stack(
          children: [
            for (var h = 0; h < hours; h++)
              Positioned(
                top: h * hourHeight,
                left: 0,
                right: 0,
                child: Divider(height: 1, color: colors.outlineVariant),
              ),
            for (final slot in slots)
              if (courses[slot.courseId] case final course?)
                Positioned(
                  top: (slot.startMinute - firstHour * 60) / 60 * hourHeight,
                  height: slot.durationMinutes / 60 * hourHeight,
                  left: lanes[slot.id]! * laneWidth,
                  width: laneWidth,
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.xxs),
                    child: _Block(
                      slot: slot,
                      course: course,
                      clashes: clashes.containsKey(slot.id),
                      onTap: () => onSlotTap(slot),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.slot,
    required this.course,
    required this.clashes,
    required this.onTap,
  });

  final TimetableSlot slot;
  final Course course;
  final bool clashes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final isLab = slot.kind == SessionKind.lab;
    final background = isLab
        ? colors.tertiaryContainer
        : colors.primaryContainer;
    final foreground = isLab
        ? colors.onTertiaryContainer
        : colors.onPrimaryContainer;
    final risk = context.status.risk.foreground;
    final description = [
      course.displayName,
      slot.kind.label(context),
      context.weekdayName(slot.weekday),
      context.timeRange(slot.startMinute, slot.endMinute),
      if (slot.room.isNotEmpty) slot.room,
      if (clashes) l10n.timetableClash,
    ].join(', ');

    return Semantics(
      button: true,
      label: description,
      excludeSemantics: true,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.smAll,
          side: clashes
              ? BorderSide(color: risk, width: Strokes.bold)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          // Short classes clip their content instead of overflowing; the
          // full description is in the semantics label and the edit page.
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              maxHeight: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(Spacing.xs),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      clashes ? Icons.warning_amber_rounded : slot.kind.icon,
                      size: IconSizes.sm,
                      color: clashes ? risk : foreground,
                    ),
                    Text(
                      course.code,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelMedium?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
