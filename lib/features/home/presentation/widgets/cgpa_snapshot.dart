import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/status_colors.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/theme/typography.dart';
import 'package:taxila_one/core/widgets/inline_state.dart';
import 'package:taxila_one/core/widgets/status_label.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/results/presentation/results_providers.dart';
import 'package:taxila_one/l10n/l10n.dart';

class CgpaSnapshot extends ConsumerWidget {
  const CgpaSnapshot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final summary = ref.watch(gpaSummaryProvider);
    final policy = ref.watch(academicPolicyProvider).value;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
        child: AsyncSection(
          value: summary,
          onRetry: () => ref.invalidate(gpaSummaryProvider),
          data: (summary) {
            final cgpa = summary.cgpa;
            if (cgpa == null || policy == null) {
              return InlineState(
                icon: Icons.school_outlined,
                message: l10n.homeNoResults,
              );
            }
            final deficient = policy.isDeficient(cgpa);
            final value = cgpa.toStringAsFixed(2);
            return InkWell(
              onTap: () => context.go(Routes.grades),
              child: Semantics(
                label: l10n.homeCgpaSemantics(
                  value,
                  summary.credits,
                  deficient
                      ? l10n.homeCgpaDeficient(
                          policy.deficientCgpaBelow.toStringAsFixed(2),
                        )
                      : l10n.homeCgpaGood,
                ),
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Spacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: Spacing.md,
                        runSpacing: Spacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(l10n.homeCgpa, style: context.text.labelLarge),
                          StatusLabel(
                            deficient ? StatusLevel.risk : StatusLevel.safe,
                            text: deficient
                                ? l10n.homeCgpaDeficientShort
                                : l10n.homeCgpaGood,
                          ),
                        ],
                      ),
                      Text(value, style: context.text.headlineMedium?.tabular),
                      Text(
                        '${l10n.homeCgpaCredits(summary.credits)} · '
                        '${l10n.estimateDisclaimer}',
                        style: context.text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
