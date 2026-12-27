import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/courses/data/drift_course_repository.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/profile/presentation/profile_providers.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Adds a course, or edits one when [courseId] is given.
class CourseFormScreen extends ConsumerWidget {
  const CourseFormScreen({this.courseId, super.key});

  final int? courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = courseId;
    final l10n = context.l10n;
    if (id == null) {
      final semester = ref.watch(profileProvider).value?.semester ?? 1;
      return _CourseForm(defaultSemester: semester);
    }
    final course = ref.watch(coursesByIdProvider);
    if (course.hasError) {
      return Scaffold(
        appBar: AppBar(),
        body: StateView.error(
          context,
          error: course.error!,
          onRetry: () => ref.invalidate(coursesProvider),
        ),
      );
    }
    if (!course.hasValue) {
      return Scaffold(appBar: AppBar(), body: StateView.loading(context));
    }
    final existing = course.requireValue[id];
    if (existing == null) {
      return Scaffold(
        appBar: AppBar(),
        body: StateView(icon: Icons.search_off, title: l10n.failureNotFound),
      );
    }
    return _CourseForm(existing: existing, defaultSemester: existing.semester);
  }
}

class _CourseForm extends ConsumerStatefulWidget {
  const _CourseForm({required this.defaultSemester, this.existing});

  final Course? existing;
  final int defaultSemester;

  @override
  ConsumerState<_CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends ConsumerState<_CourseForm> {
  static const maxSemester = 10;
  static const creditOptions = [0, 1, 2, 3, 4];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _code;
  late final TextEditingController _title;
  late final TextEditingController _instructor;
  late int _theory;
  late int _lab;
  late int _semester;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    _code = TextEditingController(text: c?.code);
    _title = TextEditingController(text: c?.title);
    _instructor = TextEditingController(text: c?.instructor);
    _theory = c?.theoryCredits ?? 3;
    _lab = c?.labCredits ?? 0;
    _semester = (c?.semester ?? widget.defaultSemester).clamp(1, maxSemester);
  }

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
    _instructor.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(courseRepositoryProvider);
    final existing = widget.existing;
    try {
      if (existing == null) {
        await repo.add(
          CourseDraft(
            code: _code.text,
            title: _title.text,
            theoryCredits: _theory,
            labCredits: _lab,
            semester: _semester,
            instructor: _instructor.text,
          ),
        );
      } else {
        await repo.update(
          existing.copyWith(
            code: _code.text,
            title: _title.text,
            theoryCredits: _theory,
            labCredits: _lab,
            semester: _semester,
            instructor: _instructor.text,
          ),
        );
      }
      if (mounted) context.pop();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(Course course) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.courseDeleteTitle(course.code),
      message: l10n.courseDeleteMessage,
      confirmLabel: l10n.actionDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(courseRepositoryProvider).delete(course.id);
      if (mounted) context.pop();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final existing = widget.existing;
    return Scaffold(
      appBar: AppBar(
        title: Text(existing == null ? l10n.courseAdd : l10n.courseEdit),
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
              TextFormField(
                controller: _code,
                decoration: InputDecoration(
                  labelText: l10n.courseCode,
                  hintText: l10n.courseCodeHint,
                ),
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(20)],
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? l10n.validationRequired
                    : null,
              ),
              const SizedBox(height: Spacing.lg),
              TextFormField(
                controller: _title,
                decoration: InputDecoration(labelText: l10n.courseTitleLabel),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(120)],
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? l10n.validationRequired
                    : null,
              ),
              const SizedBox(height: Spacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _CreditField(
                      label: l10n.courseTheoryCredits,
                      value: _theory,
                      options: creditOptions,
                      onChanged: (v) => setState(() => _theory = v),
                    ),
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: _CreditField(
                      label: l10n.courseLabCredits,
                      value: _lab,
                      options: creditOptions,
                      onChanged: (v) => setState(() => _lab = v),
                    ),
                  ),
                ],
              ),
              if (_theory + _lab == 0)
                Padding(
                  padding: const EdgeInsets.only(top: Spacing.sm),
                  child: Text(
                    l10n.courseCreditsRequired,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: Spacing.lg),
              DropdownButtonFormField<int>(
                initialValue: _semester,
                decoration: InputDecoration(labelText: l10n.profileSemester),
                items: [
                  for (var s = 1; s <= maxSemester; s++)
                    DropdownMenuItem(value: s, child: Text('$s')),
                ],
                onChanged: (v) => setState(() => _semester = v ?? _semester),
              ),
              const SizedBox(height: Spacing.lg),
              TextFormField(
                controller: _instructor,
                decoration: InputDecoration(
                  labelText: l10n.courseInstructor,
                  helperText: l10n.fieldOptional,
                ),
                textCapitalization: TextCapitalization.words,
                inputFormatters: [LengthLimitingTextInputFormatter(80)],
              ),
              const SizedBox(height: Spacing.xl),
              FilledButton(
                onPressed: _saving || _theory + _lab == 0 ? null : _save,
                child: Text(l10n.actionSave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreditField extends StatelessWidget {
  const _CreditField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final int value;
  final List<int> options;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final o in options) DropdownMenuItem(value: o, child: Text('$o')),
    ],
    onChanged: (v) => onChanged(v ?? value),
  );
}
