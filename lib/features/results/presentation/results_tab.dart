import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/numbers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/status_colors.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/theme/typography.dart';
import 'package:taxila_one/core/widgets/async_value_view.dart';
import 'package:taxila_one/core/widgets/estimate_note.dart';
import 'package:taxila_one/core/widgets/inline_state.dart';
import 'package:taxila_one/core/widgets/section_header.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/core/widgets/status_label.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/results/domain/gpa_calculator.dart';
import 'package:taxila_one/features/results/domain/semester_result.dart';
import 'package:taxila_one/features/results/presentation/results_providers.dart';
import 'package:taxila_one/features/results/presentation/widgets/gpa_trend_chart.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Past semesters: CGPA, the SGPA/CGPA trend, and every graded course.
class ResultsTab extends ConsumerWidget {
  const ResultsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final overview = ref.watch(resultsOverviewProvider);
    return AsyncValueView(
      value: overview,
      onRetry: () => ref.invalidate(resultsOverviewProvider),
      data: (o) {
        if (o.bySemester.isEmpty) {
          return StateView(
            icon: Icons.school_outlined,
            title: l10n.resultsEmptyTitle,
            message: l10n.resultsEmptyHint,
            actionLabel: l10n.resultsAdd,
            onAction: () => context.push(Routes.resultNew()),
          );
        }
        final summary = o.summary;
        final lastSemester = o.bySemester.keys.last;
        final overviewColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: Spacing.sm),
            _CgpaHeader(summary: summary, policy: o.policy),
            if (summary.unrecognized.isNotEmpty)
              InlineState(
                icon: Icons.help_outline,
                message: l10n.resultsUnrecognized(summary.unrecognized.length),
              ),
            SectionHeader(title: l10n.resultsTrendTitle),
            const SizedBox(height: Spacing.sm),
            if (summary.semesters.length >= 2)
              GpaTrendChart(
                semesters: summary.semesters,
                maxPoints: o.policy.gradeBands.first.points,
              )
            else
              Text(l10n.resultsTrendOnePoint, style: context.text.bodyMedium),
            const SizedBox(height: Spacing.md),
            const EstimateNote(),
          ],
        );
        final semesterColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: l10n.resultsSemesters,
              actionLabel: l10n.resultsAdd,
              onAction: () =>
                  context.push(Routes.resultNew(semester: lastSemester)),
            ),
            for (final MapEntry(key: semester, value: results)
                in o.bySemester.entries.toList().reversed)
              _SemesterSection(
                semester: semester,
                results: results,
                gpa: summary.semesters
                    .where((s) => s.semester == semester)
                    .firstOrNull,
                countedIds: o.countedIds,
                policy: o.policy,
              ),
          ],
        );
        return LayoutBuilder(
          builder: (context, constraints) {
            const padding = EdgeInsets.fromLTRB(
              Spacing.page,
              0,
              Spacing.page,
              Spacing.xl,
            );
            if (constraints.maxWidth < Breakpoints.medium) {
              return ListView(
                padding: padding,
                children: [overviewColumn, semesterColumn],
              );
            }
            return SingleChildScrollView(
              padding: padding,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: overviewColumn),
                  const SizedBox(width: Spacing.xl),
                  Expanded(child: semesterColumn),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _CgpaHeader extends StatelessWidget {
  const _CgpaHeader({required this.summary, required this.policy});

  final GpaSummary summary;
  final AcademicPolicy policy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cgpa = summary.cgpa;
    final deficient = cgpa != null && policy.isDeficient(cgpa);
    return Wrap(
      spacing: Spacing.lg,
      runSpacing: Spacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.homeCgpa, style: context.text.labelLarge),
            Text(
              cgpa == null ? '–' : NumberText.gpa(cgpa),
              style: context.text.displaySmall?.tabular,
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (cgpa != null)
              StatusLabel(
                deficient ? StatusLevel.risk : StatusLevel.safe,
                text: deficient
                    ? l10n.homeCgpaDeficient(
                        NumberText.gpa(policy.deficientCgpaBelow),
                      )
                    : l10n.homeCgpaGood,
              ),
            const SizedBox(height: Spacing.xs),
            Text(
              l10n.homeCgpaCredits(summary.credits),
              style: context.text.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}

class _SemesterSection extends StatelessWidget {
  const _SemesterSection({
    required this.semester,
    required this.results,
    required this.gpa,
    required this.countedIds,
    required this.policy,
  });

  final int semester;
  final List<SemesterResult> results;

  /// `null` when no result in the semester has a recognized grade.
  final SemesterGpa? gpa;
  final Set<int> countedIds;
  final AcademicPolicy policy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final gpa = this.gpa;
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.resultsSemester(semester),
              style: context.text.titleMedium,
            ),
          ),
          if (gpa != null)
            Text(
              l10n.resultsSemesterSummary(
                NumberText.gpa(gpa.sgpa),
                gpa.credits,
              ),
              style: context.text.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          for (final r in results)
            _ResultRow(
              result: r,
              note: policy.pointsFor(r.grade) == null
                  ? (Icons.help_outline, l10n.resultsNotCounted)
                  : countedIds.contains(r.id)
                  ? null
                  : (Icons.history, l10n.resultsReplaced),
            ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.result, required this.note});

  final SemesterResult result;
  final (IconData, String)? note;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final credits = l10n.resultsCredits(result.creditHours);
    final muted = context.text.bodySmall?.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    final note = this.note;
    return Semantics(
      button: true,
      label: [
        l10n.resultsGradeSemantics(
          result.courseCode,
          result.courseTitle,
          credits,
          result.grade,
        ),
        if (note != null) note.$2,
      ].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => context.push(Routes.resultEdit(result.id)),
        borderRadius: Radii.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Spacing.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${result.courseCode} · ${result.courseTitle}',
                        style: context.text.bodyMedium,
                      ),
                      Text(credits, style: muted),
                      if (note != null)
                        Row(
                          children: [
                            Icon(
                              note.$1,
                              size: IconSizes.sm,
                              color: muted?.color,
                            ),
                            const SizedBox(width: Spacing.xs),
                            Flexible(child: Text(note.$2, style: muted)),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: Spacing.md),
                Text(
                  result.grade,
                  style: context.text.titleLarge?.copyWith(
                    decoration: note == null
                        ? null
                        : TextDecoration.lineThrough,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
