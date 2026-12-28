import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/core/time/ticker.dart';
import 'package:taxila_one/core/widgets/async_value_view.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/inline_state.dart';
import 'package:taxila_one/core/widgets/section_header.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/deadlines/data/drift_deadline_repository.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_providers.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_ui.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Every deadline: overdue, today, the next seven days, later, and the
/// completed ones folded away at the bottom.
class DeadlinesScreen extends ConsumerWidget {
  const DeadlinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final agenda = ref.watch(deadlineAgendaProvider);
    final courses = ref.watch(coursesByIdProvider).value ?? const {};
    final hasAny = switch (agenda.value) {
      final a? => a.open.isNotEmpty || a.done.isNotEmpty,
      null => false,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.deadlinesTitle)),
      floatingActionButton: hasAny
          ? FloatingActionButton.extended(
              onPressed: () => context.push(Routes.deadlineNew),
              icon: const Icon(Icons.add),
              label: Text(l10n.deadlineAdd),
            )
          : null,
      body: AsyncValueView(
        value: agenda,
        onRetry: () => ref.invalidate(deadlineAgendaProvider),
        data: (agenda) {
          if (agenda.open.isEmpty && agenda.done.isEmpty) {
            return StateView(
              icon: Icons.event_available_outlined,
              title: l10n.deadlinesEmptyTitle,
              message: l10n.deadlinesEmptyHint,
              actionLabel: l10n.deadlineAdd,
              onAction: () => context.push(Routes.deadlineNew),
            );
          }
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: Spacing.maxContentWidth,
              ),
              child: ListView(
                // Room for the floating button over the last item.
                padding: const EdgeInsets.fromLTRB(
                  Spacing.page,
                  0,
                  Spacing.page,
                  Spacing.xxxl * 2,
                ),
                children: [
                  for (final MapEntry(key: bucket, value: items)
                      in agenda.open.entries) ...[
                    SectionHeader(title: bucket.label(context)),
                    for (final d in items)
                      DeadlineTile(deadline: d, course: courses[d.courseId]),
                  ],
                  if (agenda.open.isEmpty)
                    InlineState(
                      icon: Icons.task_alt,
                      message: l10n.deadlinesAllDone,
                    ),
                  if (agenda.done.isNotEmpty)
                    _DoneSection(done: agenda.done, courses: courses),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DoneSection extends StatelessWidget {
  const _DoneSection({required this.done, required this.courses});

  final List<Deadline> done;
  final Map<int, Course> courses;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Spacing.md),
    child: ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(
        context.l10n.deadlinesDone(done.length),
        style: context.text.titleMedium,
      ),
      children: [
        for (final d in done)
          DeadlineTile(deadline: d, course: courses[d.courseId]),
      ],
    ),
  );
}

/// One deadline with a done checkbox. Tapping the text opens the editor.
class DeadlineTile extends ConsumerWidget {
  const DeadlineTile({required this.deadline, this.course, super.key});

  final Deadline deadline;
  final Course? course;

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(deadlineRepositoryProvider);
    final previous = deadline.completedAt;
    final next = previous == null ? ref.read(clockProvider)() : null;
    try {
      await repository.setCompleted(deadline.id, next);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              next == null ? l10n.deadlineReopened : l10n.deadlineCompleted,
            ),
            action: SnackBarAction(
              label: l10n.actionUndo,
              onPressed: () async {
                try {
                  await repository.setCompleted(deadline.id, previous);
                } on Exception catch (e, stack) {
                  if (context.mounted) showFailureSnackBar(context, e, stack);
                }
              },
            ),
          ),
        );
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now =
        ref.watch(minuteTickerProvider).value ?? ref.read(clockProvider)();
    final done = deadline.isDone;
    final overdue = !done && deadline.dueAt.isBefore(now);
    final risk = context.status.risk.foreground;
    final muted = context.colors.onSurfaceVariant;
    final when = context.relativeDay(deadline.dueAt, now);
    final completedAt = deadline.completedAt;
    final details = [
      deadline.kind.label(context),
      ?course?.code,
      if (completedAt != null)
        l10n.deadlineDoneOn(context.relativeDay(completedAt, now))
      else if (overdue)
        l10n.deadlineOverdue(when)
      else
        when,
    ].join(' · ');
    final high = !done && deadline.priority == DeadlinePriority.high;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: done,
          semanticLabel: done
              ? l10n.deadlineMarkOpen(deadline.title)
              : l10n.deadlineMarkDone(deadline.title),
          onChanged: (_) => _toggle(context, ref),
        ),
        Expanded(
          child: Semantics(
            button: true,
            label: [
              deadline.title,
              details,
              if (high) l10n.priorityHighSemantics,
            ].join('. '),
            excludeSemantics: true,
            child: InkWell(
              onTap: () => context.push(Routes.deadlineEdit(deadline.id)),
              borderRadius: Radii.mdAll,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: Spacing.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              deadline.title,
                              style: context.text.titleSmall?.copyWith(
                                decoration: done
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: done ? muted : null,
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (overdue) ...[
                                  Icon(
                                    Icons.error_outline,
                                    size: IconSizes.sm,
                                    color: risk,
                                  ),
                                  const SizedBox(width: Spacing.xs),
                                ],
                                Icon(
                                  deadline.kind.icon,
                                  size: IconSizes.sm,
                                  color: muted,
                                ),
                                const SizedBox(width: Spacing.xs),
                                Expanded(
                                  child: Text(
                                    details,
                                    style: context.text.bodySmall?.copyWith(
                                      color: overdue ? risk : muted,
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
                        const HighPriorityLabel(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
