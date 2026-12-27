import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/core/time/ticker.dart';
import 'package:taxila_one/core/widgets/inline_state.dart';
import 'package:taxila_one/core/widgets/section_header.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_providers.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_ui.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Answers "What is due, and when?": the next few open deadlines,
/// overdue ones first.
class UpcomingDeadlines extends ConsumerWidget {
  const UpcomingDeadlines({super.key});

  static const maxShown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final deadlines = ref.watch(openDeadlinesProvider);
    final courses = ref.watch(coursesByIdProvider).value ?? const {};
    final now =
        ref.watch(minuteTickerProvider).value ?? ref.read(clockProvider)();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.homeDeadlinesSection),
        AsyncSection(
          value: deadlines,
          onRetry: () => ref.invalidate(openDeadlinesProvider),
          data: (items) {
            if (items.isEmpty) {
              return InlineState(
                icon: Icons.event_available_outlined,
                message: l10n.homeNothingDue,
              );
            }
            return Column(
              children: [
                for (final d in items.take(maxShown))
                  _DeadlineRow(
                    deadline: d,
                    courseCode: courses[d.courseId]?.code,
                    now: now,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _DeadlineRow extends StatelessWidget {
  const _DeadlineRow({
    required this.deadline,
    required this.courseCode,
    required this.now,
  });

  final Deadline deadline;
  final String? courseCode;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final overdue = deadline.dueAt.isBefore(now);
    final risk = context.status.risk.foreground;
    final when = context.relativeDay(deadline.dueAt, now);
    final high = deadline.priority == DeadlinePriority.high;
    final subtitle = [
      ?courseCode,
      if (overdue) l10n.deadlineOverdue(when) else when,
    ].join(' · ');
    final semantics = [
      deadline.kind.label(context),
      deadline.title,
      subtitle,
      if (high) l10n.priorityHighSemantics,
    ].join('. ');

    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(deadline.kind.icon, color: colors.onSurfaceVariant),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(deadline.title, style: context.text.titleSmall),
                  Row(
                    children: [
                      if (overdue) ...[
                        Icon(
                          Icons.error_outline,
                          size: IconSizes.sm,
                          color: risk,
                        ),
                        const SizedBox(width: Spacing.xs),
                      ],
                      Expanded(
                        child: Text(
                          subtitle,
                          style: context.text.bodySmall?.copyWith(
                            color: overdue ? risk : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (high) ...[
              const SizedBox(width: Spacing.sm),
              _HighPriority(label: l10n.priorityHigh),
            ],
          ],
        ),
      ),
    );
  }
}

class _HighPriority extends StatelessWidget {
  const _HighPriority({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: Radii.smAll,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.xs,
          vertical: Spacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.priority_high,
              size: IconSizes.sm,
              color: colors.onSecondaryContainer,
            ),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: context.text.labelSmall?.copyWith(
                color: colors.onSecondaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
