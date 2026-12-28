import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/core/numbers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/estimate_note.dart';
import 'package:taxila_one/core/widgets/section_header.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/planner/presentation/planner_ui.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Edits every academic rule. Changes apply to the active data mode only,
/// and are checked with [AcademicPolicy.validate] as the student types.
class PolicyEditorScreen extends ConsumerWidget {
  const PolicyEditorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policy = ref.watch(academicPolicyProvider);
    final title = Text(context.l10n.policyTitle);
    if (policy.error case final error?) {
      return Scaffold(
        appBar: AppBar(title: title),
        body: StateView.error(
          context,
          error: error,
          onRetry: () => ref.invalidate(academicPolicyProvider),
        ),
      );
    }
    if (!policy.hasValue) {
      return Scaffold(
        appBar: AppBar(title: title),
        body: StateView.loading(context),
      );
    }
    return _PolicyForm(policy: policy.requireValue);
  }
}

class _BandFields {
  _BandFields({String letter = '', String min = '', String points = ''})
    : letter = TextEditingController(text: letter),
      min = TextEditingController(text: min),
      points = TextEditingController(text: points);

  final TextEditingController letter;
  final TextEditingController min;
  final TextEditingController points;

  void dispose() {
    letter.dispose();
    min.dispose();
    points.dispose();
  }
}

class _PolicyForm extends ConsumerStatefulWidget {
  const _PolicyForm({required this.policy});

  final AcademicPolicy policy;

  @override
  ConsumerState<_PolicyForm> createState() => _PolicyFormState();
}

class _PolicyFormState extends ConsumerState<_PolicyForm> {
  static const double _numberFieldWidth = 96;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _minAttendance;
  late final TextEditingController _watchBuffer;
  late final TextEditingController _deficient;
  late final List<_BandFields> _bands;
  late final Map<CourseKind, Map<AssessmentComponent, TextEditingController>>
  _weights;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.policy;
    _minAttendance = TextEditingController(text: '${p.minAttendancePercent}');
    _watchBuffer = TextEditingController(text: '${p.attendanceWatchBuffer}');
    _deficient = TextEditingController(
      text: NumberText.marks(p.deficientCgpaBelow),
    );
    _bands = [
      for (final b in p.gradeBands)
        _BandFields(
          letter: b.letter,
          min: NumberText.marks(b.minPercent),
          points: NumberText.marks(b.points),
        ),
    ];
    _weights = {
      for (final kind in CourseKind.values)
        kind: {
          for (final c in AssessmentComponent.values)
            c: TextEditingController(
              text: NumberText.marks(p.weightsFor(kind).of(c)),
            ),
        },
    };
  }

  @override
  void dispose() {
    _minAttendance.dispose();
    _watchBuffer.dispose();
    _deficient.dispose();
    for (final b in _bands) {
      b.dispose();
    }
    for (final fields in _weights.values) {
      for (final c in fields.values) {
        c.dispose();
      }
    }
    super.dispose();
  }

  static double? _number(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  static int? _integer(TextEditingController c) => int.tryParse(c.text.trim());

  ComponentWeights? _weightsOf(CourseKind kind) {
    final f = _weights[kind]!;
    final values = [for (final c in AssessmentComponent.values) _number(f[c]!)];
    if (values.contains(null)) return null;
    return ComponentWeights(
      quizzes: values[AssessmentComponent.quiz.index]!,
      assignments: values[AssessmentComponent.assignment.index]!,
      mid: values[AssessmentComponent.mid.index]!,
      lab: values[AssessmentComponent.lab.index]!,
      finalExam: values[AssessmentComponent.finalExam.index]!,
    );
  }

  /// The policy as typed, or `null` while a number does not parse (its
  /// field says so).
  AcademicPolicy? _candidate() {
    final minAttendance = _integer(_minAttendance);
    final watchBuffer = _integer(_watchBuffer);
    final deficient = _number(_deficient);
    final theoryLab = _weightsOf(CourseKind.theoryLab);
    final theory = _weightsOf(CourseKind.theory);
    final lab = _weightsOf(CourseKind.lab);
    final bands = <GradeBand>[];
    for (final b in _bands) {
      final min = _number(b.min);
      final points = _number(b.points);
      if (min == null || points == null) return null;
      bands.add(
        GradeBand(
          letter: b.letter.text.trim(),
          minPercent: min,
          points: points,
        ),
      );
    }
    if (minAttendance == null ||
        watchBuffer == null ||
        deficient == null ||
        theoryLab == null ||
        theory == null ||
        lab == null) {
      return null;
    }
    return widget.policy.copyWith(
      minAttendancePercent: minAttendance,
      attendanceWatchBuffer: watchBuffer,
      deficientCgpaBelow: deficient,
      gradeBands: bands,
      theoryLabWeights: theoryLab,
      theoryWeights: theory,
      labWeights: lab,
    );
  }

  String _issueText(PolicyIssue issue) {
    final l10n = context.l10n;
    return switch (issue) {
      PolicyIssue.attendanceOutOfRange => l10n.policyIssueAttendance,
      PolicyIssue.gradeBandsEmpty => l10n.policyIssueBandsEmpty,
      PolicyIssue.gradeBandsNotDescending => l10n.policyIssueBandsOrder,
      PolicyIssue.gradeBandsMissingZero => l10n.policyIssueBandsZero,
      PolicyIssue.gradePointsOutOfRange => l10n.policyIssuePoints,
      PolicyIssue.gradeLettersInvalid => l10n.policyIssueLetters,
      PolicyIssue.weightsNotHundred => l10n.policyIssueWeights,
      PolicyIssue.deficiencyOutOfRange => l10n.policyIssueDeficiency,
    };
  }

  Future<void> _save() async {
    final valid = _formKey.currentState!.validate();
    final policy = _candidate();
    if (!valid || policy == null || policy.validate().isNotEmpty) {
      showMessageSnackBar(context, context.l10n.policyFixIssues);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(policyRepositoryProvider).save(policy);
      if (!mounted) return;
      showMessageSnackBar(context, context.l10n.policySaved);
      context.pop();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reset() async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.policyResetTitle,
      message: l10n.policyResetMessage,
      confirmLabel: l10n.policyReset,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(policyRepositoryProvider).resetToDefault();
      if (mounted) context.pop();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    }
  }

  void _changed() => setState(() {});

  String? _numberCheck(String? v) {
    if (double.tryParse((v ?? '').trim().replaceAll(',', '.')) == null) {
      return context.l10n.markInvalidNumber;
    }
    return null;
  }

  Widget _numberField(
    TextEditingController controller,
    String label, {
    bool decimal = true,
  }) => TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    inputFormatters: [
      FilteringTextInputFormatter.allow(RegExp(decimal ? '[0-9.,]' : '[0-9]')),
      LengthLimitingTextInputFormatter(6),
    ],
    validator: _numberCheck,
    onChanged: (_) => _changed(),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final policy = widget.policy;
    final candidate = _candidate();
    final issues = candidate?.validate() ?? const <PolicyIssue>[];
    final edited = policy != AcademicPolicy.ugProspectus;
    final muted = context.text.bodySmall?.copyWith(
      color: context.colors.onSurfaceVariant,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.policyTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: Spacing.maxContentWidth,
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  Spacing.page,
                  Spacing.sm,
                  Spacing.page,
                  Spacing.xl,
                ),
                children: [
                  Text(l10n.policySource(policy.source), style: muted),
                  if (edited) Text(l10n.policyEdited, style: muted),
                  const SizedBox(height: Spacing.sm),
                  const EstimateNote(),
                  SectionHeader(title: l10n.policyAttendanceSection),
                  const SizedBox(height: Spacing.sm),
                  _numberField(
                    _minAttendance,
                    l10n.policyMinAttendance,
                    decimal: false,
                  ),
                  const SizedBox(height: Spacing.md),
                  _numberField(
                    _watchBuffer,
                    l10n.policyWatchBuffer,
                    decimal: false,
                  ),
                  SectionHeader(title: l10n.policyGradesSection),
                  Text(l10n.policyGradesHint, style: muted),
                  for (final band in _bands) _bandRow(band),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () =>
                          setState(() => _bands.add(_BandFields())),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.policyAddBand),
                    ),
                  ),
                  SectionHeader(title: l10n.policyWeightsSection),
                  for (final (kind, title) in [
                    (CourseKind.theoryLab, l10n.policyWeightsTheoryLab),
                    (CourseKind.theory, l10n.policyWeightsTheory),
                    (CourseKind.lab, l10n.policyWeightsLab),
                  ])
                    _weightsBlock(kind, title),
                  SectionHeader(title: l10n.policyStandingSection),
                  const SizedBox(height: Spacing.sm),
                  _numberField(_deficient, l10n.policyDeficient),
                  const SizedBox(height: Spacing.lg),
                  if (issues.isNotEmpty)
                    Semantics(
                      liveRegion: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final issue in issues)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: Spacing.sm,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.error_outline,
                                    color: context.colors.error,
                                  ),
                                  const SizedBox(width: Spacing.sm),
                                  Expanded(
                                    child: Text(
                                      _issueText(issue),
                                      style: context.text.bodyMedium?.copyWith(
                                        color: context.colors.error,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.actionSave),
                  ),
                  if (edited) ...[
                    const SizedBox(height: Spacing.sm),
                    TextButton(
                      onPressed: _saving ? null : _reset,
                      child: Text(l10n.policyReset),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bandRow(_BandFields band) {
    final l10n = context.l10n;
    final letter = band.letter.text.trim();
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _numberFieldWidth,
            child: TextFormField(
              controller: band.letter,
              decoration: InputDecoration(labelText: l10n.policyBandLetter),
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [LengthLimitingTextInputFormatter(3)],
              onChanged: (_) => _changed(),
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Expanded(child: _numberField(band.min, l10n.policyBandMin)),
          const SizedBox(width: Spacing.sm),
          Expanded(child: _numberField(band.points, l10n.policyBandPoints)),
          IconButton(
            tooltip: l10n.policyRemoveBand(letter),
            onPressed: () => setState(() {
              _bands.remove(band);
              band.dispose();
            }),
            icon: const Icon(Icons.remove_circle_outline),
          ),
        ],
      ),
    );
  }

  Widget _weightsBlock(CourseKind kind, String title) {
    final l10n = context.l10n;
    final total = _weightsOf(kind)?.total;
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: context.text.titleSmall),
          for (final component in AssessmentComponent.values)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.sm),
              child: Row(
                children: [
                  Expanded(child: Text(component.label(context))),
                  const SizedBox(width: Spacing.sm),
                  SizedBox(
                    width: _numberFieldWidth,
                    child: _numberField(
                      _weights[kind]![component]!,
                      component.label(context),
                    ),
                  ),
                ],
              ),
            ),
          if (total != null)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Text(
                l10n.policyWeightsTotal(NumberText.marks(total)),
                textAlign: TextAlign.end,
                style: context.text.labelLarge,
              ),
            ),
        ],
      ),
    );
  }
}
