import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/presentation/course_ui.dart';
import 'package:taxila_one/features/timetable/data/drift_timetable_repository.dart';
import 'package:taxila_one/features/timetable/domain/schedule.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';
import 'package:taxila_one/features/timetable/presentation/timetable_providers.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Adds a weekly class, or edits one when [slotId] is given.
class SlotFormScreen extends ConsumerWidget {
  const SlotFormScreen({this.slotId, this.initialWeekday, super.key});

  final int? slotId;
  final int? initialWeekday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final data = ref.watch(timetableDataProvider);
    if (data.hasError) {
      return Scaffold(
        appBar: AppBar(),
        body: StateView.error(
          context,
          error: data.error!,
          onRetry: () => ref.invalidate(timetableDataProvider),
        ),
      );
    }
    if (!data.hasValue) {
      return Scaffold(appBar: AppBar(), body: StateView.loading(context));
    }
    final value = data.requireValue;
    if (value.courses.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.timetableAddClass)),
        body: StateView(
          icon: Icons.menu_book_outlined,
          title: l10n.coursesEmptyTitle,
          message: l10n.timetableNeedsCourse,
          actionLabel: l10n.courseAdd,
          onAction: () => context.pushReplacement(Routes.courseNew),
        ),
      );
    }
    TimetableSlot? existing;
    if (slotId case final id?) {
      existing = value.slots.where((s) => s.id == id).firstOrNull;
      if (existing == null) {
        return Scaffold(
          appBar: AppBar(),
          body: StateView(icon: Icons.search_off, title: l10n.failureNotFound),
        );
      }
    }
    return _SlotForm(
      existing: existing,
      initialWeekday: initialWeekday,
      data: value,
    );
  }
}

class _SlotForm extends ConsumerStatefulWidget {
  const _SlotForm({required this.data, this.existing, this.initialWeekday});

  final TimetableSlot? existing;
  final int? initialWeekday;
  final TimetableData data;

  @override
  ConsumerState<_SlotForm> createState() => _SlotFormState();
}

class _SlotFormState extends ConsumerState<_SlotForm> {
  static const int _defaultStart = 8 * 60 + 30;
  static const int _defaultLength = 80;

  late int _courseId;
  late SessionKind _kind;
  late int _weekday;
  late int _start;
  late int _end;
  late final TextEditingController _room;
  bool _saving = false;

  List<Course> get _courses =>
      widget.data.courses.values.toList()
        ..sort((a, b) => a.code.compareTo(b.code));

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    _courseId = s?.courseId ?? _courses.first.id;
    _kind = s?.kind ?? _kindFor(_courseId);
    _weekday = s?.weekday ?? (widget.initialWeekday ?? DateTime.monday);
    _start = s?.startMinute ?? _defaultStart;
    _end = s?.endMinute ?? _defaultStart + _defaultLength;
    _room = TextEditingController(text: s?.room);
  }

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  SessionKind _kindFor(int courseId) =>
      widget.data.courses[courseId]?.kind == CourseKind.lab
      ? SessionKind.lab
      : SessionKind.theory;

  bool get _timesValid => _end > _start;

  Future<void> _pickTime({required bool start}) async {
    final current = start ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    final minute = picked.hour * 60 + picked.minute;
    setState(() {
      if (start) {
        // Keep the class length when moving the start.
        final length = _end - _start;
        _start = minute;
        _end = (minute + (length > 0 ? length : _defaultLength)).clamp(
          minute + 1,
          24 * 60,
        );
      } else {
        _end = minute;
      }
    });
  }

  TimetableSlot get _candidate => TimetableSlot(
    id: widget.existing?.id ?? 0,
    courseId: _courseId,
    weekday: _weekday,
    startMinute: _start,
    endMinute: _end,
    room: _room.text,
    kind: _kind,
  );

  Future<void> _save() async {
    final l10n = context.l10n;
    final candidate = _candidate;
    final clashes = Schedule.clashesWith(
      candidate,
      widget.data.slots,
      ignoreId: widget.existing?.id,
    );
    if (clashes.isNotEmpty) {
      final list = clashes
          .map(
            (s) => l10n.timetableClashItem(
              widget.data.courses[s.courseId]?.code ?? '',
              context.weekdayShort(s.weekday),
              context.timeRange(s.startMinute, s.endMinute),
            ),
          )
          .join('\n');
      final proceed = await showConfirmDialog(
        context,
        title: l10n.timetableClashTitle,
        message: l10n.timetableClashMessage(list),
        confirmLabel: l10n.timetableSaveAnyway,
      );
      if (!proceed || !mounted) return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(timetableRepositoryProvider).save(candidate);
      if (mounted) context.pop();
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(TimetableSlot slot) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.timetableDeleteTitle,
      message: l10n.timetableDeleteMessage,
      confirmLabel: l10n.actionDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(timetableRepositoryProvider).delete(slot.id);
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
        title: Text(
          existing == null ? l10n.timetableAddClass : l10n.timetableEditClass,
        ),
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
        child: ListView(
          padding: const EdgeInsets.all(Spacing.page),
          children: [
            DropdownButtonFormField<int>(
              initialValue: _courseId,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.timetableCourse),
              items: [
                for (final c in _courses)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(c.displayName, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (id) {
                if (id == null) return;
                setState(() {
                  _courseId = id;
                  if (existing == null) _kind = _kindFor(id);
                });
              },
            ),
            const SizedBox(height: Spacing.lg),
            Text(l10n.timetableKind, style: context.text.labelLarge),
            const SizedBox(height: Spacing.sm),
            SegmentedButton<SessionKind>(
              segments: [
                for (final k in SessionKind.values)
                  ButtonSegment(
                    value: k,
                    label: Text(k.label(context)),
                    icon: Icon(k.icon),
                  ),
              ],
              selected: {_kind},
              onSelectionChanged: (v) => setState(() => _kind = v.first),
            ),
            const SizedBox(height: Spacing.lg),
            DropdownButtonFormField<int>(
              initialValue: _weekday,
              decoration: InputDecoration(labelText: l10n.timetableWeekday),
              items: [
                for (var d = DateTime.monday; d <= DateTime.sunday; d++)
                  DropdownMenuItem(
                    value: d,
                    child: Text(context.weekdayName(d)),
                  ),
              ],
              onChanged: (d) => setState(() => _weekday = d ?? _weekday),
            ),
            const SizedBox(height: Spacing.lg),
            Wrap(
              spacing: Spacing.md,
              runSpacing: Spacing.md,
              children: [
                _TimeField(
                  label: l10n.timetableStarts,
                  value: context.minuteOfDay(_start),
                  onTap: () => _pickTime(start: true),
                ),
                _TimeField(
                  label: l10n.timetableEnds,
                  value: context.minuteOfDay(_end % (24 * 60)),
                  onTap: () => _pickTime(start: false),
                  error: _timesValid ? null : l10n.timetableEndBeforeStart,
                ),
              ],
            ),
            const SizedBox(height: Spacing.lg),
            TextField(
              controller: _room,
              decoration: InputDecoration(
                labelText: l10n.timetableRoom,
                hintText: l10n.timetableRoomHint,
                helperText: l10n.fieldOptional,
              ),
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
            ),
            const SizedBox(height: Spacing.xl),
            FilledButton(
              onPressed: _saving || !_timesValid ? null : _save,
              child: Text(l10n.actionSave),
            ),
          ],
        ),
      ),
    );
  }
}

/// Read-only field that opens a time picker.
class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.onTap,
    this.error,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final String? error;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 140, maxWidth: 220),
    child: Semantics(
      button: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.mdAll,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            errorText: error,
            suffixIcon: const Icon(Icons.schedule),
          ),
          child: Text(value, style: context.text.bodyLarge),
        ),
      ),
    ),
  );
}
