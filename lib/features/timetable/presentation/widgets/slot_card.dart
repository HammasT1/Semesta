import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/presentation/course_ui.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// One class in the day view: time on the left, course and room on the
/// right, with a clash warning if it overlaps another class.
class SlotCard extends StatelessWidget {
  const SlotCard({
    required this.slot,
    required this.course,
    required this.clashesWith,
    required this.onTap,
    this.isNow = false,
    super.key,
  });

  final TimetableSlot slot;
  final Course course;

  /// Courses this slot overlaps; empty if none.
  final List<Course> clashesWith;
  final VoidCallback onTap;
  final bool isNow;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final risk = context.status.risk;
    final room = slot.room.isEmpty ? null : slot.room;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: isNow
          ? RoundedRectangleBorder(
              borderRadius: Radii.lgAll,
              side: BorderSide(color: colors.primary, width: Strokes.bold),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    context.timeRange(slot.startMinute, slot.endMinute),
                    style: context.text.labelLarge,
                  ),
                  SessionKindLabel(slot.kind),
                  if (isNow)
                    Text(
                      l10n.timetableNow,
                      style: context.text.labelLarge?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.sm),
              Text(course.displayName, style: context.text.titleMedium),
              if (room != null) ...[
                const SizedBox(height: Spacing.xs),
                _IconLine(icon: Icons.place_outlined, text: room),
              ],
              if (course.instructor case final instructor?) ...[
                const SizedBox(height: Spacing.xxs),
                _IconLine(icon: Icons.person_outline, text: instructor),
              ],
              if (clashesWith.isNotEmpty) ...[
                const SizedBox(height: Spacing.sm),
                _IconLine(
                  icon: Icons.warning_amber_rounded,
                  text: l10n.timetableClashesWith(
                    clashesWith.map((c) => c.code).join(', '),
                  ),
                  color: risk.foreground,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(icon, size: IconSizes.md, color: c),
        ),
        const SizedBox(width: Spacing.xs),
        Expanded(
          child: Text(text, style: context.text.bodyMedium?.copyWith(color: c)),
        ),
      ],
    );
  }
}
