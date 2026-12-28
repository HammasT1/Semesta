import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/core/widgets/async_value_view.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/estimate_note.dart';
import 'package:taxila_one/core/widgets/inline_state.dart';
import 'package:taxila_one/core/widgets/section_header.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/attendance/data/drift_attendance_repository.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/attendance/domain/attendance_repository.dart';
import 'package:taxila_one/features/attendance/presentation/attendance_providers.dart';
import 'package:taxila_one/features/attendance/presentation/attendance_ui.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/attendance_marker.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/safety_margin_strip.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/what_if_simulator.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// One course: its safety margin, marking for any date, the what-if
/// simulator and the full history.
class CourseAttendanceScreen extends ConsumerWidget {
  const CourseAttendanceScreen({required this.courseId, super.key});

  final int courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(courseAttendanceDetailProvider(courseId));
    final course = detail.value?.course;
    return Scaffold(
      appBar: AppBar(title: Text(course?.code ?? context.l10n.navAttendance)),
      body: AsyncValueView(
        value: detail,
        onRetry: () => ref.invalidate(courseAttendanceDetailProvider(courseId)),
        data: (detail) => detail == null
            ? StateView(
                icon: Icons.search_off,
                title: context.l10n.failureNotFound,
              )
            : _Body(detail: detail),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.detail});

  final CourseAttendanceDetail detail;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final course = detail.course;
    final outlook = detail.outlook;
    final tally = outlook.tally;
    final courseLabel = '${course.code} ${course.title}';

    final summary = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(course.title, style: context.text.titleLarge),
        const SizedBox(height: Spacing.md),
        SafetyMarginStrip(outlook: outlook, courseLabel: courseLabel),
        const SizedBox(height: Spacing.sm),
        Text(
          l10n.attendanceTallyDetail(
            tally.attended,
            tally.held,
            tally.cancelled,
          ),
          style: context.text.bodyMedium,
        ),
        const SizedBox(height: Spacing.sm),
        const EstimateNote(),
        SectionHeader(title: l10n.attendanceMarkClass),
        _MarkClassPanel(courseId: course.id),
        SectionHeader(title: l10n.whatIfTitle),
        WhatIfSimulator(
          tally: tally,
          thresholdPercent: outlook.thresholdPercent,
          watchBuffer: detail.policy.attendanceWatchBuffer,
          courseLabel: courseLabel,
        ),
      ],
    );
    final history = _History(records: detail.records);

    return LayoutBuilder(
      builder: (context, constraints) {
        const padding = EdgeInsets.fromLTRB(
          Spacing.page,
          Spacing.sm,
          Spacing.page,
          Spacing.xl,
        );
        if (constraints.maxWidth < Breakpoints.medium) {
          return ListView(padding: padding, children: [summary, history]);
        }
        return SingleChildScrollView(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: summary),
              const SizedBox(width: Spacing.xl),
              Expanded(child: history),
            ],
          ),
        );
      },
    );
  }
}

/// Adds a record for any past date: extra or make-up classes, or a day
/// the student forgot to mark.
class _MarkClassPanel extends ConsumerStatefulWidget {
  const _MarkClassPanel({required this.courseId});

  final int courseId;

  @override
  ConsumerState<_MarkClassPanel> createState() => _MarkClassPanelState();
}

class _MarkClassPanelState extends ConsumerState<_MarkClassPanel> {
  /// How far back a class can be marked.
  static const maxDaysBack = 365;

  /// `null` means today, so the default follows the date if the screen
  /// stays open past midnight.
  DateTime? _date;
  bool _saving = false;

  DateTime _today() {
    final now = ref.read(clockProvider)();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _pickDate() async {
    final today = _today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: today.subtract(const Duration(days: maxDaysBack)),
      lastDate: today,
    );
    if (picked != null && mounted) {
      setState(() => _date = picked == today ? null : picked);
    }
  }

  Future<void> _mark(AttendanceStatus status) async {
    final date = _date ?? _today();
    final l10n = context.l10n;
    final message = l10n.attendanceAdded(
      status.label(context),
      context.shortDate(date),
    );
    setState(() => _saving = true);
    try {
      await ref
          .read(attendanceRepositoryProvider)
          .mark(courseId: widget.courseId, date: date, status: status);
      if (mounted) showMessageSnackBar(context, message);
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = _date;
    final dateText = date == null
        ? l10n.attendanceDateToday
        : context.shortDate(date);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.attendanceMarkClassHint,
          style: context.text.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _saving ? null : _pickDate,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(l10n.attendanceDate(dateText)),
          ),
        ),
        AttendanceMarker(onSelected: _saving ? null : _mark),
      ],
    );
  }
}

class _History extends ConsumerWidget {
  const _History({required this.records});

  final List<AttendanceRecord> records;

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    AttendanceRecord record,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(attendanceRepositoryProvider);
    final action = await showModalBottomSheet<_HistoryAction>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _RecordSheet(record: record),
    );
    if (action == null || !context.mounted) return;
    try {
      switch (action) {
        case _Change(:final status):
          await repository.changeStatus(record.id, status);
        case _Delete():
          await repository.delete(record.id);
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(l10n.historyDeleted),
                action: SnackBarAction(
                  label: l10n.actionUndo,
                  onPressed: () => _restore(context, repository, record),
                ),
              ),
            );
      }
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  Future<void> _restore(
    BuildContext context,
    AttendanceRepository repository,
    AttendanceRecord record,
  ) async {
    try {
      await repository.mark(
        courseId: record.courseId,
        date: record.date,
        status: record.status,
        slotId: record.slotId,
      );
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.historyTitle),
        if (records.isEmpty)
          InlineState(icon: Icons.history, message: l10n.historyEmpty)
        else
          for (final record in records)
            _HistoryTile(
              record: record,
              onTap: () => _edit(context, ref, record),
            ),
      ],
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.record, required this.onTap});

  final AttendanceRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = record.status;
    final tone = context.status.of(status.level);
    final date = context.longDate(record.date);
    final label = status.label(context);
    return Semantics(
      label: context.l10n.historyRecordSemantics(date, label),
      button: true,
      excludeSemantics: true,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(status.icon, color: tone.foreground),
        title: Text(date),
        subtitle: Text(label),
        trailing: const Icon(Icons.edit_outlined),
        onTap: onTap,
      ),
    );
  }
}

sealed class _HistoryAction {
  const _HistoryAction();
}

final class _Change extends _HistoryAction {
  const _Change(this.status);
  final AttendanceStatus status;
}

final class _Delete extends _HistoryAction {
  const _Delete();
}

class _RecordSheet extends StatelessWidget {
  const _RecordSheet({required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Spacing.page,
          0,
          Spacing.page,
          Spacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.historyChangeTitle(context.longDate(record.date)),
                style: context.text.titleLarge,
              ),
            ),
            const SizedBox(height: Spacing.md),
            AttendanceMarker(
              selected: record.status,
              onSelected: (status) => navigator.pop(
                status == record.status ? null : _Change(status),
              ),
            ),
            const SizedBox(height: Spacing.sm),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.delete_outline, color: context.colors.error),
              title: Text(
                l10n.historyDelete,
                style: TextStyle(color: context.colors.error),
              ),
              onTap: () => navigator.pop(const _Delete()),
            ),
          ],
        ),
      ),
    );
  }
}
