import 'package:flutter/material.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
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
