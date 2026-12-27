import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/theme/typography.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/core/widgets/inline_state.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/courses/presentation/course_ui.dart';
import 'package:taxila_one/features/timetable/presentation/timetable_providers.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Answers "What class is next, and where?" at a glance.
class NextClassCard extends ConsumerWidget {
  const NextClassCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final next = ref.watch(nextClassProvider);
    final hasCourses = ref.watch(coursesProvider).value?.isNotEmpty ?? false;
    final colors = context.colors;

    return Card(
      color: colors.primaryContainer,
      shape: const RoundedRectangleBorder(borderRadius: Radii.lgAll),
      clipBehavior: Clip.antiAlias,
      child: AsyncSection(
        value: next,
        onRetry: () => ref.invalidate(nextClassProvider),
        data: (next) {
          if (next == null) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
              child: hasCourses
                  ? InlineState(
                      icon: Icons.calendar_view_week_outlined,
                      message: l10n.homeNoTimetable,
                      actionLabel: l10n.timetableAddClass,
                      onAction: () => context.push(Routes.slotNew()),
                    )
                  : InlineState(
                      icon: Icons.menu_book_outlined,
                      message: l10n.homeNoCourses,
                      actionLabel: l10n.courseAdd,
                      onAction: () => context.push(Routes.courseNew),
                    ),
            );
          }
          final o = next.occurrence;
          final ongoing = o.isOngoingAt(next.now);
          final countdown = _countdown(context, next);
          final room = o.slot.room;
          final onColor = colors.onPrimaryContainer;
          final secondary = context.text.bodyMedium?.copyWith(color: onColor);
          return InkWell(
            onTap: () => context.go(Routes.timetable),
            child: Padding(
              padding: const EdgeInsets.all(Spacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: Spacing.sm,
                    runSpacing: Spacing.xs,
                    children: [
                      Text(
                        ongoing ? l10n.homeClassNow : l10n.homeNextClass,
                        style: context.text.labelLarge?.copyWith(
                          color: onColor,
                        ),
                      ),
                      SessionKindLabel(o.slot.kind),
                    ],
                  ),
                  const SizedBox(height: Spacing.xs),
                  Text(
                    next.course.displayName,
                    style: context.text.titleLarge?.copyWith(color: onColor),
                  ),
                  const SizedBox(height: Spacing.xs),
                  Wrap(
                    spacing: Spacing.md,
                    runSpacing: Spacing.xxs,
                    children: [
                      _Meta(
                        icon: Icons.schedule,
                        text: context.timeRange(
                          o.slot.startMinute,
                          o.slot.endMinute,
                        ),
                        style: secondary,
                      ),
                      _Meta(
                        icon: Icons.place_outlined,
                        text: room.isEmpty ? l10n.homeNoRoom : room,
                        style: secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.sm),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      countdown,
                      style: context.text.headlineSmall?.tabular.copyWith(
                        color: onColor,
                      ),
                    ),
                  ),
                  Text(
                    _later(context, next),
                    style: context.text.bodySmall?.copyWith(color: onColor),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _countdown(BuildContext context, NextClass next) {
    final l10n = context.l10n;
    final o = next.occurrence;
    if (o.isOngoingAt(next.now)) {
      return l10n.homeEndsIn(context.duration(o.end.difference(next.now)));
    }
    final days = calendarDaysBetween(next.now, o.start);
    final time = context.timeOf(o.start);
    return switch (days) {
      0 => l10n.homeStartsIn(context.duration(o.start.difference(next.now))),
      1 => l10n.relativeTomorrow(time),
      _ => l10n.relativeWeekday(context.weekdayName(o.start.weekday), time),
    };
  }

  static String _later(BuildContext context, NextClass next) {
    final l10n = context.l10n;
    final isToday = calendarDaysBetween(next.now, next.occurrence.start) == 0;
    if (!isToday) return l10n.homeNoMoreToday;
    if (next.laterToday == 0) return l10n.homeLastToday;
    return l10n.homeMoreToday(next.laterToday);
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text, this.style});

  final IconData icon;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(
        child: Icon(icon, size: IconSizes.sm, color: style?.color),
      ),
      const SizedBox(width: Spacing.xs),
      Flexible(child: Text(text, style: style)),
    ],
  );
}
