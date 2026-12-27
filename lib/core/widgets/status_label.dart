import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/status_colors.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Icon + word + tint for a [StatusLevel]. The icon and word carry the
/// meaning on their own; color only reinforces it.
class StatusLabel extends StatelessWidget {
  const StatusLabel(this.level, {this.text, super.key});

  final StatusLevel level;

  /// Overrides the default word for [level] (e.g. "Good standing").
  final String? text;

  static IconData iconFor(StatusLevel level) => switch (level) {
    StatusLevel.safe => Icons.check_circle_outline,
    StatusLevel.watch => Icons.visibility_outlined,
    StatusLevel.risk => Icons.warning_amber_rounded,
    StatusLevel.neutral => Icons.remove_circle_outline,
  };

  static String textFor(BuildContext context, StatusLevel level) {
    final l10n = context.l10n;
    return switch (level) {
      StatusLevel.safe => l10n.statusSafe,
      StatusLevel.watch => l10n.statusWatch,
      StatusLevel.risk => l10n.statusRisk,
      StatusLevel.neutral => l10n.statusNoData,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tone = context.status.of(level);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.container,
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
            Icon(iconFor(level), size: IconSizes.sm, color: tone.onContainer),
            const SizedBox(width: Spacing.xs),
            // Flexible + ellipsis: never overflows, never wraps per letter.
            Flexible(
              child: Text(
                text ?? textFor(context, level),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelMedium?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
