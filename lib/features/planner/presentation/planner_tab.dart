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
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/estimate_note.dart';
import 'package:taxila_one/core/widgets/section_header.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/core/widgets/status_label.dart';
import 'package:taxila_one/features/courses/presentation/course_ui.dart';
import 'package:taxila_one/features/planner/data/drift_planner_prefs_repository.dart';
import 'package:taxila_one/features/planner/domain/semester_forecast.dart';
import 'package:taxila_one/features/planner/presentation/planner_providers.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// This semester: predicted SGPA/CGPA, a target CGPA, and each course's
/// standing from its marks.
class PlannerTab extends ConsumerWidget {
  const PlannerTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final overview = ref.watch(plannerOverviewProvider);
    return AsyncValueView(
      value: overview,
      onRetry: () => ref.invalidate(plannerOverviewProvider),
      data: (o) {
        if (o.courses.isEmpty) {
          return StateView(
            icon: Icons.calculate_outlined,
            title: l10n.attendanceNoCoursesTitle,
            message: l10n.plannerNoCoursesHint,
            actionLabel: l10n.courseAdd,
            onAction: () => context.push(Routes.courseNew),
          );
        }
        final summary = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: l10n.plannerForecastTitle),
            _Forecast(overview: o),
            SectionHeader(title: l10n.plannerTargetTitle),
            _TargetPanel(overview: o),
            const SizedBox(height: Spacing.md),
            const EstimateNote(),
          ],
        );
        final courses = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: l10n.plannerCourses),
            for (final (i, item) in o.courses.indexed) ...[
              if (i > 0) const Divider(height: 1),
              _CourseRow(item: item),
            ],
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
              return ListView(padding: padding, children: [summary, courses]);
            }
            return SingleChildScrollView(
              padding: padding,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: summary),
                  const SizedBox(width: Spacing.xl),
                  Expanded(child: courses),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _Forecast extends StatelessWidget {
  const _Forecast({required this.overview});

  final PlannerOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final forecast = overview.forecast;
    final sgpa = forecast.sgpa;
    final cgpa = forecast.cgpa;
    final leftOut = overview.courses
        .where((c) => c.expectedGrade == null)
        .length;
    final muted = context.text.bodySmall?.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    if (sgpa == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
        child: Text(l10n.plannerForecastNone, style: context.text.bodyMedium),
      );
    }
    final deficient = cgpa != null && overview.policy.isDeficient(cgpa);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: l10n.plannerForecastSemantics(
            NumberText.gpa(sgpa),
            cgpa == null ? '–' : NumberText.gpa(cgpa),
          ),
          excludeSemantics: true,
          child: Wrap(
            spacing: Spacing.xl,
            runSpacing: Spacing.sm,
            children: [
              _Figure(label: l10n.plannerPredictedSgpa, value: sgpa),
              if (cgpa != null)
                _Figure(label: l10n.plannerPredictedCgpa, value: cgpa),
            ],
          ),
        ),
        if (cgpa != null) ...[
          const SizedBox(height: Spacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusLabel(
              deficient ? StatusLevel.risk : StatusLevel.safe,
              text: deficient
                  ? l10n.homeCgpaDeficient(
                      NumberText.gpa(overview.policy.deficientCgpaBelow),
                    )
                  : l10n.homeCgpaGood,
            ),
          ),
        ],
        const SizedBox(height: Spacing.sm),
        Text(l10n.plannerForecastBasis(forecast.credits), style: muted),
        if (leftOut > 0) Text(l10n.plannerLeftOut(leftOut), style: muted),
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: context.text.labelLarge),
      Text(NumberText.gpa(value), style: context.text.headlineMedium?.tabular),
    ],
  );
}

class _TargetPanel extends ConsumerStatefulWidget {
  const _TargetPanel({required this.overview});

  final PlannerOverview overview;

  @override
  ConsumerState<_TargetPanel> createState() => _TargetPanelState();
}

class _TargetPanelState extends ConsumerState<_TargetPanel> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _field;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final target = widget.overview.targetCgpa;
    _field = TextEditingController(
      text: target == null ? '' : NumberText.gpa(target),
    );
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  double get _max => widget.overview.policy.gradeBands.first.points;

  double? _parse(String? text) =>
      double.tryParse((text ?? '').trim().replaceAll(',', '.'));

  Future<void> _save(double? target) async {
    setState(() => _saving = true);
    try {
      await ref.read(plannerPrefsRepositoryProvider).setTargetCgpa(target);
      if (target == null) _field.clear();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) await _save(_parse(_field.text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final overview = widget.overview;
    final target = overview.targetCgpa;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _field,
            decoration: InputDecoration(labelText: l10n.plannerTargetField),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            validator: (v) {
              final value = _parse(v);
              return value == null || value < 0 || value > _max
                  ? l10n.plannerTargetInvalid(NumberText.gpa(_max))
                  : null;
            },
          ),
        ),
        Wrap(
          spacing: Spacing.sm,
          children: [
            TextButton(
              onPressed: _saving ? null : _submit,
              child: Text(l10n.plannerTargetSet),
            ),
            if (target != null)
              TextButton(
                onPressed: _saving ? null : () => _save(null),
                child: Text(l10n.plannerTargetClear),
              ),
          ],
        ),
        if (target != null)
          Semantics(
            liveRegion: true,
            child: _TargetOutcomeView(target: target, outcome: overview.target),
          ),
      ],
    );
  }
}

class _TargetOutcomeView extends StatelessWidget {
  const _TargetOutcomeView({required this.target, required this.outcome});

  final double target;
  final TargetOutcome? outcome;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (level, label, message) = switch (outcome) {
      null => (StatusLevel.neutral, null, l10n.plannerTargetNoCourses),
      TargetNeedsSgpa(:final sgpa, :final band) => (
        StatusLevel.watch,
        l10n.plannerTargetReachable,
        l10n.plannerTargetNeeds(
          // Round up so the advice is never a hair too low.
          NumberText.gpa((sgpa * 100 - 1e-6).ceil() / 100),
          band.letter,
        ),
      ),
      TargetImpossible(:final bestCgpa) => (
        StatusLevel.risk,
        l10n.plannerTargetOutOfReach,
        l10n.plannerTargetImpossible(NumberText.gpa(bestCgpa)),
      ),
      TargetSecured() => (
        StatusLevel.safe,
        l10n.plannerTargetAlreadyMet,
        l10n.plannerTargetSecured(NumberText.gpa(target)),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) StatusLabel(level, text: label),
        const SizedBox(height: Spacing.xs),
        Text(message, style: context.text.bodyMedium),
      ],
    );
  }
}

class _CourseRow extends StatelessWidget {
  const _CourseRow({required this.item});

  final CoursePlanItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final plan = item.plan;
    final settled = plan.settledPercent;
    final projected = plan.projectedPercent;
    final status = switch ((settled, projected, item.gradeFromMarks)) {
      (final double s, _, final String grade) => l10n.plannerFinalGrade(
        grade,
        NumberText.percent(s),
      ),
      (null, final double p, final String grade) => l10n.plannerHeadingFor(
        grade,
        NumberText.percent(p),
      ),
      _ => l10n.plannerNoMarks,
    };
    final expected = item.expectedGrade;
    return Semantics(
      button: true,
      label: [
        item.course.displayName,
        status,
        l10n.plannerExpectedSemantics(expected ?? l10n.plannerNoExpected),
      ].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => context.push(Routes.gradesCourse(item.course.id)),
        borderRadius: Radii.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Spacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.course.displayName,
                      style: context.text.titleSmall,
                    ),
                    const SizedBox(height: Spacing.xxs),
                    Text(
                      status,
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.md),
              Column(
                children: [
                  Text(expected ?? '–', style: context.text.titleLarge),
                  Text(l10n.plannerExpected, style: context.text.labelSmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
