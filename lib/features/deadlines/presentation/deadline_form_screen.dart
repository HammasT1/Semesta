import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/notifications/notification_providers.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/courses/presentation/course_ui.dart';
import 'package:taxila_one/features/deadlines/data/drift_deadline_repository.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/deadlines/domain/deadline_reminder_planner.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_providers.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_reminders.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_ui.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Adds a deadline, or edits one when [deadlineId] is given.
class DeadlineFormScreen extends ConsumerWidget {
  const DeadlineFormScreen({this.deadlineId, super.key});

  final int? deadlineId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final courses = ref.watch(coursesProvider);
    final deadlines = ref.watch(allDeadlinesProvider);
    final id = deadlineId;
    final error = courses.error ?? (id == null ? null : deadlines.error);
    if (error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: StateView.error(
          context,
          error: error,
          onRetry: () => ref
            ..invalidate(coursesProvider)
            ..invalidate(allDeadlinesProvider),
        ),
      );
    }
    if (!courses.hasValue || (id != null && !deadlines.hasValue)) {
      return Scaffold(appBar: AppBar(), body: StateView.loading(context));
    }
    if (id == null) return _DeadlineForm(courses: courses.requireValue);
    final existing = deadlines.requireValue
        .where((d) => d.id == id)
        .firstOrNull;
    if (existing == null) {
      return Scaffold(
        appBar: AppBar(),
        body: StateView(icon: Icons.search_off, title: l10n.failureNotFound),
      );
    }
    return _DeadlineForm(courses: courses.requireValue, existing: existing);
  }
}

class _DeadlineForm extends ConsumerStatefulWidget {
  const _DeadlineForm({required this.courses, this.existing});

  final List<Course> courses;
  final Deadline? existing;

  @override
  ConsumerState<_DeadlineForm> createState() => _DeadlineFormState();
}

class _DeadlineFormState extends ConsumerState<_DeadlineForm> {
  /// New deadlines default to tomorrow at 23:59 with a one-day reminder,
  /// the most common shape of a submission deadline.
  static const int _defaultDueMinute = 23 * 60 + 59;
  static const int _defaultReminder = 24 * 60;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late DeadlineKind _kind;
  late DeadlinePriority _priority;
  late DateTime _due;
  int? _courseId;
  int? _reminder;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.existing;
    _title = TextEditingController(text: d?.title);
    _notes = TextEditingController(text: d?.notes);
    _kind = d?.kind ?? DeadlineKind.assignment;
    _priority = d?.priority ?? DeadlinePriority.normal;
    _courseId = d?.courseId;
    // A course that was deleted no longer exists to pick.
    if (!widget.courses.any((c) => c.id == _courseId)) _courseId = null;
    if (d != null) {
      _due = d.dueAt;
      _reminder = d.reminderMinutesBefore;
    } else {
      final now = ref.read(clockProvider)();
      _due = DateTime(now.year, now.month, now.day + 1, 0, _defaultDueMinute);
      _reminder = _defaultReminder;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _due = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _due.hour,
        _due.minute,
      ),
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_due),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _due = DateTime(
        _due.year,
        _due.month,
        _due.day,
        picked.hour,
        picked.minute,
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final existing = widget.existing;
    try {
      await ref
          .read(deadlineRepositoryProvider)
          .save(
            Deadline(
              id: existing?.id ?? 0,
              kind: _kind,
              title: _title.text,
              dueAt: _due,
              priority: _priority,
              courseId: _courseId,
              reminderMinutesBefore: _reminder,
              completedAt: existing?.completedAt,
              notes: _notes.text,
            ),
          );
      await _askPermissionIfNeeded();
      if (mounted) context.pop();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// The first deadline with a reminder is when the OS question makes
  /// sense to the student.
  Future<void> _askPermissionIfNeeded() async {
    if (_reminder == null) return;
    if (!ref.read(appSettingsControllerProvider).deadlineReminders) return;
    final gateway = ref.read(notificationGatewayProvider);
    if (!await gateway.isPermitted()) await gateway.requestPermission();
  }

  Future<void> _delete(Deadline deadline) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.deadlineDeleteTitle,
      message: l10n.deadlineDeleteMessage,
      confirmLabel: l10n.actionDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(deadlineRepositoryProvider).delete(deadline.id);
      if (mounted) context.pop();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final existing = widget.existing;
    final remindersOn = ref.watch(
      appSettingsControllerProvider.select((s) => s.deadlineReminders),
    );
    final now = ref.read(clockProvider)();
    final blocked =
        ref.watch(deadlineReminderSyncProvider).value?.status ==
        DeadlineReminderStatus.blocked;
    final reminder = _reminder;
    final remindAt = reminder == null
        ? null
        : _due.subtract(Duration(minutes: reminder));
    final reminderNote = remindAt == null
        ? null
        : !remindersOn
        ? l10n.deadlineRemindersOff
        : !remindAt.isAfter(now)
        ? l10n.deadlineReminderPast
        : blocked
        ? l10n.deadlineReminderBlocked
        : l10n.deadlineReminderAt(
            '${context.shortDate(remindAt)}, ${context.timeOf(remindAt)}',
          );
    final leadOptions = {
      ...DeadlineReminderPlanner.leadOptions,
      // Keep an unusual stored value (e.g. from a backup) selectable.
      ?reminder,
    }.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: Text(existing == null ? l10n.deadlineAdd : l10n.deadlineEdit),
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
              _Label(l10n.deadlineFieldKind),
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.xs,
                children: [
                  for (final kind in DeadlineKind.values)
                    ChoiceChip(
                      avatar: Icon(kind.icon, size: IconSizes.sm),
                      showCheckmark: false,
                      label: Text(kind.label(context)),
                      selected: _kind == kind,
                      onSelected: (_) => setState(() => _kind = kind),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.lg),
              TextFormField(
                controller: _title,
                decoration: InputDecoration(labelText: l10n.deadlineFieldTitle),
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(
                    DriftDeadlineRepository.maxTitleLength,
                  ),
                ],
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? l10n.validationRequired
                    : null,
              ),
              const SizedBox(height: Spacing.lg),
              DropdownButtonFormField<int?>(
                initialValue: _courseId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.deadlineFieldCourse,
                ),
                items: [
                  DropdownMenuItem(child: Text(l10n.deadlineNoCourse)),
                  for (final c in widget.courses)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text(
                        c.displayName,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _courseId = v),
              ),
              const SizedBox(height: Spacing.lg),
              _Label(l10n.deadlineFieldDue),
              Wrap(
                spacing: Spacing.sm,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(context.longDate(_due)),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule),
                    label: Text(context.timeOf(_due)),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.lg),
              _Label(l10n.deadlineFieldPriority),
              Wrap(
                spacing: Spacing.sm,
                children: [
                  for (final p in DeadlinePriority.values)
                    ChoiceChip(
                      label: Text(p.label(context)),
                      selected: _priority == p,
                      onSelected: (_) => setState(() => _priority = p),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.lg),
              DropdownButtonFormField<int?>(
                initialValue: _reminder,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.deadlineFieldReminder,
                  helperText: reminderNote,
                  helperMaxLines: 3,
                ),
                items: [
                  DropdownMenuItem(child: Text(l10n.deadlineReminderNone)),
                  for (final m in leadOptions)
                    DropdownMenuItem(
                      value: m,
                      child: Text(
                        l10n.deadlineReminderBefore(
                          reminderLeadLabel(context, m),
                        ),
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _reminder = v),
              ),
              const SizedBox(height: Spacing.lg),
              TextFormField(
                controller: _notes,
                decoration: InputDecoration(
                  labelText: l10n.deadlineFieldNotes,
                  helperText: l10n.fieldOptional,
                ),
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 5,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(
                    DriftDeadlineRepository.maxNotesLength,
                  ),
                ],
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

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Spacing.sm),
    child: Text(
      text,
      style: context.text.labelLarge?.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
    ),
  );
}
