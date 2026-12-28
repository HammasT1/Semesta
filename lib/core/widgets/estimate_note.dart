import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// "Estimate, confirm with your department", shown under every computed
/// academic result.
class EstimateNote extends StatelessWidget {
  const EstimateNote({super.key});

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(Icons.info_outline, size: IconSizes.sm, color: color),
        ),
        const SizedBox(width: Spacing.xs),
        Expanded(
          child: Text(
            context.l10n.estimateDisclaimer,
            style: context.text.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
