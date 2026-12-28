import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/core/numbers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/features/planner/data/drift_assessment_repository.dart';
import 'package:taxila_one/features/planner/domain/assessment.dart';
import 'package:taxila_one/features/planner/domain/assessment_repository.dart';
import 'package:taxila_one/features/planner/presentation/planner_ui.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Adds marks to a course, or edits [existing]. Deleting offers Undo.
Future<void> showMarkSheet(
  BuildContext context, {
  required int courseId,
  required List<AssessmentComponent> components,
  Assessment? existing,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final deleted = await showModalBottomSheet<Assessment>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _MarkSheet(
      courseId: courseId,
      components: components,
      existing: existing,
    ),
  );
  if (deleted == null || !context.mounted) return;
  final container = ProviderScope.containerOf(context, listen: false);
  final repository = container.read(assessmentRepositoryProvider);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.markDeleted),
        action: SnackBarAction(
          label: l10n.actionUndo,
          onPressed: () => _restore(context, repository, deleted),
        ),
      ),
    );
}

Future<void> _restore(
  BuildContext context,
  AssessmentRepository repository,
  Assessment deleted,
) async {
  try {
    await repository.save(deleted.copyWith(id: 0));
  } on Exception catch (e, stack) {
    if (context.mounted) showFailureSnackBar(context, e, stack);
  }
}

class _MarkSheet extends ConsumerStatefulWidget {
  const _MarkSheet({
    required this.courseId,
    required this.components,
    this.existing,
  });

  final int courseId;
  final List<AssessmentComponent> components;
  final Assessment? existing;

  @override
  ConsumerState<_MarkSheet> createState() => _MarkSheetState();
}

class _MarkSheetState extends ConsumerState<_MarkSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _total;
  late final TextEditingController _obtained;
  late AssessmentComponent _component;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    _component = a?.component ?? widget.components.first;
    _title = TextEditingController(text: a?.title);
    _total = TextEditingController(
      text: a == null ? '' : NumberText.marks(a.total),
    );
    final obtained = a?.obtained;
    _obtained = TextEditingController(
      text: obtained == null ? '' : NumberText.marks(obtained),
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _total.dispose();
    _obtained.dispose();
    super.dispose();
  }

  static double? _parse(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final obtained = _obtained.text.trim();
    try {
      await ref
          .read(assessmentRepositoryProvider)
          .save(
            Assessment(
              id: widget.existing?.id ?? 0,
              courseId: widget.courseId,
              component: _component,
              title: _title.text,
              total: _parse(_total.text)!,
              obtained: obtained.isEmpty ? null : _parse(obtained),
            ),
          );
      if (mounted) Navigator.of(context).pop();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(Assessment existing) async {
    setState(() => _saving = true);
    try {
      await ref.read(assessmentRepositoryProvider).delete(existing.id);
      if (mounted) Navigator.of(context).pop(existing);
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final existing = widget.existing;
    final components = [
      ...widget.components,
      // An item in a part the course no longer weighs stays editable.
      if (!widget.components.contains(_component)) _component,
    ];
    final numberInput = <TextInputFormatter>[
      FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
      LengthLimitingTextInputFormatter(7),
    ];

    return SafeArea(
      child: Padding(
        // Lift the form above the keyboard.
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Spacing.page,
            0,
            Spacing.page,
            Spacing.lg,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    existing == null ? l10n.planAddMark : l10n.markEdit,
                    style: context.text.titleLarge,
                  ),
                ),
                const SizedBox(height: Spacing.lg),
                DropdownButtonFormField<AssessmentComponent>(
                  initialValue: _component,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.markFieldComponent,
                  ),
                  items: [
                    for (final c in components)
                      DropdownMenuItem(value: c, child: Text(c.label(context))),
                  ],
                  onChanged: (v) =>
                      setState(() => _component = v ?? _component),
                ),
                const SizedBox(height: Spacing.lg),
                TextFormField(
                  controller: _title,
                  decoration: InputDecoration(
                    labelText: l10n.markFieldTitle,
                    hintText: l10n.markFieldTitleHint,
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(
                      DriftAssessmentRepository.maxTitleLength,
                    ),
                  ],
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.validationRequired
                      : null,
                ),
                const SizedBox(height: Spacing.lg),
                TextFormField(
                  controller: _obtained,
                  decoration: InputDecoration(
                    labelText: l10n.markFieldObtained,
                    helperText: l10n.markFieldObtainedHint,
                    helperMaxLines: 3,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  inputFormatters: numberInput,
                  validator: (v) {
                    final text = v?.trim() ?? '';
                    if (text.isEmpty) return null;
                    final value = _parse(text);
                    if (value == null) return l10n.markInvalidNumber;
                    final total = _parse(_total.text);
                    if (value < 0 || (total != null && value > total)) {
                      return l10n.markObtainedRange(
                        total == null ? '–' : NumberText.marks(total),
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: Spacing.lg),
                TextFormField(
                  controller: _total,
                  decoration: InputDecoration(labelText: l10n.markFieldTotal),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  inputFormatters: numberInput,
                  validator: (v) {
                    final value = _parse(v ?? '');
                    if (value == null) return l10n.markInvalidNumber;
                    if (value <= 0) return l10n.markTotalPositive;
                    return null;
                  },
                ),
                const SizedBox(height: Spacing.xl),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.actionSave),
                ),
                if (existing != null) ...[
                  const SizedBox(height: Spacing.sm),
                  TextButton.icon(
                    onPressed: _saving ? null : () => _delete(existing),
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.error,
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n.actionDelete),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
