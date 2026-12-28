import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/core/numbers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/async_value_view.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/estimate_note.dart';
import 'package:taxila_one/core/widgets/inline_state.dart';
import 'package:taxila_one/core/widgets/section_header.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/courses/presentation/course_ui.dart';
import 'package:taxila_one/features/planner/data/drift_planner_prefs_repository.dart';
import 'package:taxila_one/features/planner/domain/assessment.dart';
import 'package:taxila_one/features/planner/domain/grade_planner.dart';
import 'package:taxila_one/features/planner/presentation/planner_providers.dart';
import 'package:taxila_one/features/planner/presentation/planner_ui.dart';
import 'package:taxila_one/features/planner/presentation/widgets/mark_sheet.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// One course: marks so far, what the final needs for each grade, the
/// expected grade, and the marks themselves.
class CoursePlanScreen extends ConsumerWidget {
  const CoursePlanScreen({required this.courseId, super.key});

  final int courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(coursePlanDetailProvider(courseId));
    return Scaffold(
      appBar: AppBar(
        title: Text(detail.value?.item.course.code ?? context.l10n.navGrades),
      ),
      body: AsyncValueView(
        value: detail,
        onRetry: () => ref.invalidate(coursePlanDetailProvider(courseId)),
        data: (detail) => detail == null
            ? StateView(
                icon: Icons.search_off,
                title: context.l10n.failureNotFound,
              )
            : _Body(item: detail.item, policy: detail.policy),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.item, required this.policy});

  final CoursePlanItem item;
  final AcademicPolicy policy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final course = item.course;
    final plan = item.plan;
    final weighted = [for (final c in plan.components) c.component];

    final standing = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(course.title, style: context.text.titleLarge),
        Text(
          '${course.credits(context)} · ${course.kind.label(context)}',
          style: context.text.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        SectionHeader(title: l10n.planSoFar),
        for (final c in plan.components) _ComponentRow(standing: c),
        if (plan.assumed)
          InlineState(icon: Icons.info_outline, message: l10n.planAssumed),
        if (plan.ignoredItems > 0)
          InlineState(
            icon: Icons.warning_amber_rounded,
            message: l10n.planIgnored(plan.ignoredItems),
          ),
        SectionHeader(title: l10n.planFinalTitle),
        _FinalNeeds(plan: plan, policy: policy),
        const SizedBox(height: Spacing.md),
        const EstimateNote(),
      ],
    );
    final choices = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.planExpectedTitle),
        _ExpectedGrade(item: item, policy: policy),
        SectionHeader(
          title: l10n.planMarksTitle,
          actionLabel: l10n.planAddMark,
          onAction: () =>
              showMarkSheet(context, courseId: course.id, components: weighted),
        ),
        _MarksList(item: item, components: weighted),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        const padding = EdgeInsets.fromLTRB(
          Spacing.page,
          Spacing.sm,
          Spacing.page,
          Spacing.xl,
        );
        if (constraints.maxWidth < Breakpoints.medium) {
          return ListView(padding: padding, children: [standing, choices]);
        }
        return SingleChildScrollView(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: standing),
              const SizedBox(width: Spacing.xl),
              Expanded(child: choices),
            ],
          ),
        );
      },
    );
  }
}

class _ComponentRow extends StatelessWidget {
  const _ComponentRow({required this.standing});

  final ComponentStanding standing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fraction = standing.fraction;
    final score = fraction == null
        ? l10n.planComponentUnmarked
        : l10n.planComponentMarked(
            NumberText.marks(standing.obtained),
            NumberText.marks(standing.outOf),
            NumberText.percent(fraction * 100),
          );
    final weight = l10n.planComponentWeight(
      NumberText.percent(standing.weight),
    );
    return Semantics(
      container: true,
      label: '${standing.component.label(context)}, $weight. $score',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
        // Wrap: at large text sizes the score moves under the name.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Spacing.md,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: standing.component.label(context),
                    style: context.text.titleSmall,
                  ),
                  TextSpan(text: '  $weight', style: context.text.bodySmall),
                ],
              ),
            ),
            Text(score, style: context.text.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _FinalNeeds extends StatelessWidget {
  const _FinalNeeds({required this.plan, required this.policy});

  final CoursePlan plan;
  final AcademicPolicy policy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!plan.hasMarks) {
      return InlineState(icon: Icons.edit_note, message: l10n.planNoMarks);
    }
    final settled = plan.settledPercent;
    if (settled != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.planSettled(
              NumberText.percent(settled),
              policy.gradeFor(settled).letter,
            ),
            style: context.text.titleMedium,
          ),
          if (plan.finalWeight == 0) ...[
            const SizedBox(height: Spacing.xs),
            Text(l10n.planNoFinal, style: context.text.bodySmall),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.planFinalHint, style: context.text.bodySmall),
        const SizedBox(height: Spacing.sm),
        for (final band in policy.gradeBands)
          // The bottom band starts at 0 and is always reached.
          if (band.minPercent > 0)
            if (plan.needFor(band) case final need?)
              Semantics(
                container: true,
                label: l10n.planNeedSemantics(band.letter, need.text(context)),
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                  child: Row(
                    children: [
                      SizedBox(
                        width: Spacing.xxxl,
                        child: Text(
                          band.letter,
                          style: context.text.titleMedium,
                        ),
                      ),
                      Flexible(child: need.label(context)),
                    ],
                  ),
                ),
              ),
      ],
    );
  }
}

class _ExpectedGrade extends ConsumerWidget {
  const _ExpectedGrade({required this.item, required this.policy});

  final CoursePlanItem item;
  final AcademicPolicy policy;

  Future<void> _set(BuildContext context, WidgetRef ref, String? grade) async {
    try {
      await ref
          .read(plannerPrefsRepositoryProvider)
          .setExpectedGrade(item.course.id, grade);
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fromMarks = item.gradeFromMarks;
    final muted = context.text.bodySmall?.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.planExpectedHint, style: muted),
        const SizedBox(height: Spacing.sm),
        Wrap(
          spacing: Spacing.sm,
          runSpacing: Spacing.xs,
          children: [
            for (final band in policy.gradeBands)
              ChoiceChip(
                label: Text(band.letter),
                selected: item.expectedGrade == band.letter,
                onSelected: (_) => _set(context, ref, band.letter),
              ),
          ],
        ),
        if (fromMarks != null || item.chosenGrade != null)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Spacing.sm,
            children: [
              if (fromMarks != null)
                Text(l10n.planExpectedFromMarks(fromMarks), style: muted),
              if (item.chosenGrade != null && fromMarks != null)
                TextButton(
                  onPressed: () => _set(context, ref, null),
                  child: Text(l10n.planUseMarks),
                ),
            ],
          ),
      ],
    );
  }
}

class _MarksList extends StatelessWidget {
  const _MarksList({required this.item, required this.components});

  final CoursePlanItem item;
  final List<AssessmentComponent> components;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (item.marks.isEmpty) {
      return InlineState(
        icon: Icons.edit_note,
        message: l10n.planMarksEmpty,
        actionLabel: l10n.planAddMark,
        onAction: () => showMarkSheet(
          context,
          courseId: item.course.id,
          components: components,
        ),
      );
    }
    final byComponent = <AssessmentComponent, List<Assessment>>{};
    for (final m in item.marks) {
      byComponent.putIfAbsent(m.component, () => []).add(m);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final component in AssessmentComponent.values)
          if (byComponent[component] case final marks?) ...[
            Padding(
              padding: const EdgeInsets.only(top: Spacing.sm),
              child: Text(
                component.label(context),
                style: context.text.labelLarge,
              ),
            ),
            for (final mark in marks)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(mark.title),
                trailing: Text(switch (mark.obtained) {
                  final obtained? => l10n.markScore(
                    NumberText.marks(obtained),
                    NumberText.marks(mark.total),
                  ),
                  null => l10n.markNotMarked,
                }, style: context.text.bodyMedium),
                onTap: () => showMarkSheet(
                  context,
                  courseId: item.course.id,
                  components: components,
                  existing: mark,
                ),
              ),
          ],
      ],
    );
  }
}
