import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';
import 'package:taxila_one/l10n/l10n.dart';

extension CourseKindUi on CourseKind {
  String label(BuildContext context) => switch (this) {
    CourseKind.theory => context.l10n.courseKindTheory,
    CourseKind.lab => context.l10n.courseKindLab,
    CourseKind.theoryLab => context.l10n.courseKindTheoryLab,
  };
}

extension SessionKindUi on SessionKind {
  String label(BuildContext context) => switch (this) {
    SessionKind.theory => context.l10n.sessionTheory,
    SessionKind.lab => context.l10n.sessionLab,
  };

  IconData get icon => switch (this) {
    SessionKind.theory => Icons.menu_book_outlined,
    SessionKind.lab => Icons.science_outlined,
  };
}

extension CourseText on Course {
  /// "CS-303 · Operating Systems"
  String get displayName => '$code · $title';

  /// "3+1 credit hours"
  String credits(BuildContext context) =>
      context.l10n.courseCredits(theoryCredits, labCredits, creditHours);
}

/// Icon + word for theory or lab. Labs also get a tinted chip, but the
/// icon and word are what carry the meaning.
class SessionKindLabel extends StatelessWidget {
  const SessionKindLabel(this.kind, {super.key});

  final SessionKind kind;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isLab = kind == SessionKind.lab;
    final foreground = isLab
        ? colors.onTertiaryContainer
        : colors.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isLab ? colors.tertiaryContainer : colors.surfaceContainerHigh,
        borderRadius: Radii.smAll,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.sm,
          vertical: Spacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(kind.icon, size: IconSizes.sm, color: foreground),
            const SizedBox(width: Spacing.xs),
            Text(
              kind.label(context),
              maxLines: 1,
              softWrap: false,
              style: context.text.labelMedium?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}
