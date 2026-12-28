import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/deadlines/domain/deadline_agenda.dart';
import 'package:taxila_one/l10n/l10n.dart';

extension DeadlineKindUi on DeadlineKind {
  IconData get icon => switch (this) {
    DeadlineKind.assignment => Icons.assignment_outlined,
    DeadlineKind.quiz => Icons.quiz_outlined,
    DeadlineKind.exam => Icons.event_note_outlined,
    DeadlineKind.project => Icons.folder_outlined,
    DeadlineKind.other => Icons.flag_outlined,
  };

  String label(BuildContext context) => switch (this) {
    DeadlineKind.assignment => context.l10n.deadlineKindAssignment,
    DeadlineKind.quiz => context.l10n.deadlineKindQuiz,
    DeadlineKind.exam => context.l10n.deadlineKindExam,
    DeadlineKind.project => context.l10n.deadlineKindProject,
    DeadlineKind.other => context.l10n.deadlineKindOther,
  };
}

extension DeadlinePriorityUi on DeadlinePriority {
  String label(BuildContext context) => switch (this) {
    DeadlinePriority.low => context.l10n.priorityLow,
    DeadlinePriority.normal => context.l10n.priorityNormal,
    DeadlinePriority.high => context.l10n.priorityHigh,
  };
}

extension DeadlineBucketUi on DeadlineBucket {
  String label(BuildContext context) => switch (this) {
    DeadlineBucket.overdue => context.l10n.deadlineBucketOverdue,
    DeadlineBucket.today => context.l10n.deadlineBucketToday,
    DeadlineBucket.thisWeek => context.l10n.deadlineBucketThisWeek,
    DeadlineBucket.later => context.l10n.deadlineBucketLater,
  };
}

/// "1 hour", "12 hours", "2 days", "1 week".
String reminderLeadLabel(BuildContext context, int minutes) {
  const hour = 60;
  const day = 24 * hour;
  const week = 7 * day;
  final l10n = context.l10n;
  if (minutes > 0 && minutes % week == 0) {
    return l10n.durationWeeksLong(minutes ~/ week);
  }
  if (minutes > 0 && minutes % day == 0) {
    return l10n.durationDaysLong(minutes ~/ day);
  }
  if (minutes > 0 && minutes % hour == 0) {
    return l10n.durationHoursLong(minutes ~/ hour);
  }
  return l10n.durationMinutes(minutes);
}

/// Icon + word for high priority. Normal and low are not flagged, so the
/// label stays meaningful.
class HighPriorityLabel extends StatelessWidget {
  const HighPriorityLabel({super.key});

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
              context.l10n.priorityHigh,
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
