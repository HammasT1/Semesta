import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// "Unofficial student project" notice, shown on Welcome and About.
class UnofficialNote extends StatelessWidget {
  const UnofficialNote({super.key});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(
        child: Icon(
          Icons.info_outline,
          size: IconSizes.md,
          color: context.colors.onSurfaceVariant,
        ),
      ),
      const SizedBox(width: Spacing.sm),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.unofficialProject,
              style: context.text.labelLarge,
            ),
            const SizedBox(height: Spacing.xxs),
            Text(
              context.l10n.unofficialProjectDetail,
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
    ],
  );
}
