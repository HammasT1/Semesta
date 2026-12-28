import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/results/data/drift_results_repository.dart';
import 'package:taxila_one/features/results/domain/semester_result.dart';
import 'package:taxila_one/features/results/presentation/results_providers.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Adds a result from a finished semester, or edits one when [resultId]
/// is given.
class ResultFormScreen extends ConsumerWidget {
  const ResultFormScreen({this.resultId, this.initialSemester, super.key});

  final int? resultId;
  final int? initialSemester;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final policy = ref.watch(academicPolicyProvider);
    final results = ref.watch(semesterResultsProvider);
    final id = resultId;
    final error = policy.error ?? (id == null ? null : results.error);
    if (error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: StateView.error(
          context,
          error: error,
          onRetry: () => ref
            ..invalidate(academicPolicyProvider)
            ..invalidate(semesterResultsProvider),
        ),
      );
    }
    if (!policy.hasValue || (id != null && !results.hasValue)) {
      return Scaffold(appBar: AppBar(), body: StateView.loading(context));
    }
    if (id == null) {
      return _ResultForm(
        policy: policy.requireValue,
        initialSemester: initialSemester,
      );
    }
    final existing = results.requireValue.where((r) => r.id == id).firstOrNull;
    if (existing == null) {
      return Scaffold(
        appBar: AppBar(),
        body: StateView(icon: Icons.search_off, title: l10n.failureNotFound),
      );
    }
    return _ResultForm(policy: policy.requireValue, existing: existing);
  }
}

class _ResultForm extends ConsumerStatefulWidget {
  const _ResultForm({
    required this.policy,
    this.existing,
    this.initialSemester,
  });

  final AcademicPolicy policy;
  final SemesterResult? existing;
  final int? initialSemester;

  @override
  ConsumerState<_ResultForm> createState() => _ResultFormState();
}

class _ResultFormState extends ConsumerState<_ResultForm> {
  static const maxCredits = 6;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _code;
  late final TextEditingController _title;
  late int _semester;
  late int _credits;
  String? _grade;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    _code = TextEditingController(text: r?.courseCode);
    _title = TextEditingController(text: r?.courseTitle);
    _semester = (r?.semester ?? widget.initialSemester ?? 1).clamp(
      1,
      DriftResultsRepository.maxSemester,
    );
    _credits = (r?.creditHours ?? 3).clamp(1, maxCredits);
    _grade = r?.grade;
  }

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(resultsRepositoryProvider)
          .save(
            SemesterResult(
              id: widget.existing?.id ?? 0,
              semester: _semester,
              courseCode: _code.text,
              courseTitle: _title.text,
              creditHours: _credits,
              grade: _grade!,
            ),
          );
      if (mounted) context.pop();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(SemesterResult result) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.resultDeleteTitle(result.courseCode),
      message: l10n.resultDeleteMessage,
      confirmLabel: l10n.actionDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(resultsRepositoryProvider).delete(result.id);
      if (mounted) context.pop();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final existing = widget.existing;
    final letters = [
      for (final band in widget.policy.gradeBands) band.letter,
      // Keep a stored grade the current scale no longer has, so it shows.
      if (_grade case final grade? when widget.policy.pointsFor(grade) == null)
        grade,
    ];
    String? required(String? v) =>
        (v == null || v.trim().isEmpty) ? l10n.validationRequired : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(existing == null ? l10n.resultsAdd : l10n.resultsEdit),
        actions: [
          if (existing != null)
            IconButton(
              tooltip: l10n.actionDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _saving ? null : () => _delete(existing),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(Spacing.page),
            children: [
              DropdownButtonFormField<int>(
                initialValue: _semester,
                decoration: InputDecoration(labelText: l10n.profileSemester),
                items: [
                  for (var s = 1; s <= DriftResultsRepository.maxSemester; s++)
                    DropdownMenuItem(value: s, child: Text('$s')),
                ],
                onChanged: (v) => setState(() => _semester = v ?? _semester),
              ),
              const SizedBox(height: Spacing.lg),
              TextFormField(
                controller: _code,
                decoration: InputDecoration(
                  labelText: l10n.courseCode,
                  hintText: l10n.courseCodeHint,
                ),
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(
                    DriftResultsRepository.maxCodeLength,
                  ),
                ],
                validator: required,
              ),
              const SizedBox(height: Spacing.lg),
              TextFormField(
                controller: _title,
                decoration: InputDecoration(labelText: l10n.courseTitleLabel),
                textCapitalization: TextCapitalization.words,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(
                    DriftResultsRepository.maxTitleLength,
                  ),
                ],
                validator: required,
              ),
              const SizedBox(height: Spacing.lg),
              DropdownButtonFormField<int>(
                initialValue: _credits,
                decoration: InputDecoration(labelText: l10n.resultFieldCredits),
                items: [
                  for (var c = 1; c <= maxCredits; c++)
                    DropdownMenuItem(value: c, child: Text('$c')),
                ],
                onChanged: (v) => setState(() => _credits = v ?? _credits),
              ),
              const SizedBox(height: Spacing.lg),
              DropdownButtonFormField<String>(
                initialValue: _grade,
                decoration: InputDecoration(labelText: l10n.resultFieldGrade),
                items: [
                  for (final letter in letters)
                    DropdownMenuItem(value: letter, child: Text(letter)),
                ],
                validator: (v) => v == null ? l10n.validationRequired : null,
                onChanged: (v) => setState(() => _grade = v),
              ),
              const SizedBox(height: Spacing.xl),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(l10n.actionSave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
