import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/core/time/ticker.dart';
import 'package:taxila_one/core/widgets/async_value_view.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/timetable/domain/schedule.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';
import 'package:taxila_one/features/timetable/presentation/timetable_providers.dart';
import 'package:taxila_one/features/timetable/presentation/widgets/class_reminder_sheet.dart';
import 'package:taxila_one/features/timetable/presentation/widgets/slot_card.dart';
import 'package:taxila_one/features/timetable/presentation/widgets/week_grid.dart';
import 'package:taxila_one/l10n/l10n.dart';

enum TimetableView { day, week }

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  TimetableView _view = TimetableView.day;
  int? _weekday;

  void _openSlot(TimetableSlot slot) => context.push(Routes.slotEdit(slot.id));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final data = ref.watch(timetableDataProvider);
    final now =
        ref.watch(minuteTickerProvider).value ?? ref.read(clockProvider)();
    final hasCourses = data.value?.courses.isNotEmpty ?? false;
    final hasSlots = data.value?.slots.isNotEmpty ?? false;
    final remindersOn = ref.watch(
      appSettingsControllerProvider.select((s) => s.classReminders),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navTimetable),
        actions: [
          if (hasSlots)
            IconButton(
              tooltip: l10n.reminderSheetTitle,
              icon: Icon(
                remindersOn
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none,
              ),
              onPressed: () => showClassReminderSheet(context),
            ),
          if (hasCourses)
            IconButton(
              tooltip: l10n.timetableAddClass,
              icon: const Icon(Icons.add),
              onPressed: () => context.push(
                Routes.slotNew(weekday: _weekday ?? now.weekday),
              ),
            ),
        ],
      ),
      body: AsyncValueView(
        value: data,
        onRetry: () => ref.invalidate(timetableDataProvider),
        data: (data) {
          if (data.courses.isEmpty) {
            return StateView(
              icon: Icons.menu_book_outlined,
              title: l10n.coursesEmptyTitle,
              message: l10n.timetableNeedsCourse,
              actionLabel: l10n.courseAdd,
              onAction: () => context.push(Routes.courseNew),
            );
          }
          if (!hasSlots) {
            return StateView(
              icon: Icons.calendar_view_week_outlined,
              title: l10n.timetableEmptyTitle,
              message: l10n.timetableEmptyMessage,
              actionLabel: l10n.timetableAddClass,
              onAction: () =>
                  context.push(Routes.slotNew(weekday: now.weekday)),
            );
          }
          final weekday = _weekday ?? _defaultWeekday(data.slots, now);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.page),
                child: SegmentedButton<TimetableView>(
                  segments: [
                    ButtonSegment(
                      value: TimetableView.day,
                      label: Text(l10n.timetableDay),
                      icon: const Icon(Icons.view_agenda_outlined),
                    ),
                    ButtonSegment(
                      value: TimetableView.week,
                      label: Text(l10n.timetableWeek),
                      icon: const Icon(Icons.calendar_view_week_outlined),
                    ),
                  ],
                  selected: {_view},
                  onSelectionChanged: (v) => setState(() => _view = v.first),
                ),
              ),
              if (data.clashes.isNotEmpty)
                _ClashBanner(count: data.clashes.length),
              Expanded(
                child: switch (_view) {
                  TimetableView.day => _DayView(
                    data: data,
                    weekday: weekday,
                    now: now,
                    onWeekday: (d) => setState(() => _weekday = d),
                    onSlotTap: _openSlot,
                  ),
                  TimetableView.week => WeekGrid(
                    slots: data.slots,
                    courses: data.courses,
                    clashes: data.clashes,
                    today: now.weekday,
                    onSlotTap: _openSlot,
                  ),
                },
              ),
            ],
          );
        },
      ),
    );
  }

  /// Today, unless today is a weekend without classes; then Monday.
  static int _defaultWeekday(List<TimetableSlot> slots, DateTime now) {
    final today = now.weekday;
    if (today >= DateTime.saturday && !slots.any((s) => s.weekday == today)) {
      return DateTime.monday;
    }
    return today;
  }
}

class _ClashBanner extends StatelessWidget {
  const _ClashBanner({required this.count});

  /// Number of classes involved in a clash.
  final int count;

  @override
  Widget build(BuildContext context) {
    final tone = context.status.risk;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.page,
        Spacing.sm,
        Spacing.page,
        0,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tone.container,
          borderRadius: Radii.mdAll,
        ),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: tone.onContainer),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: Text(
                  context.l10n.timetableClashBanner(count),
                  style: context.text.bodyMedium?.copyWith(
                    color: tone.onContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  const _DayView({
    required this.data,
    required this.weekday,
    required this.now,
    required this.onWeekday,
    required this.onSlotTap,
  });

  final TimetableData data;
  final int weekday;
  final DateTime now;
  final ValueChanged<int> onWeekday;
  final ValueChanged<TimetableSlot> onSlotTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final weekend =
        data.slots.any((s) => s.weekday >= DateTime.saturday) ||
        weekday >= DateTime.saturday;
    final days = [
      for (var d = DateTime.monday; d <= DateTime.friday; d++) d,
      if (weekend) ...[DateTime.saturday, DateTime.sunday],
    ];
    // Date this weekday falls on in the current week, so "now" can be
    // highlighted when viewing today.
    final date = DateTime(now.year, now.month, now.day + weekday - now.weekday);
    final occurrences = Schedule.on(date, data.slots);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.page,
            vertical: Spacing.sm,
          ),
          child: _WeekdayBar(
            days: days,
            selected: weekday,
            today: now.weekday,
            onSelected: onWeekday,
          ),
        ),
        Expanded(
          child: occurrences.isEmpty
              ? StateView(
                  icon: Icons.free_breakfast_outlined,
                  title: l10n.timetableFreeDay(context.weekdayName(weekday)),
                  actionLabel: l10n.timetableAddClass,
                  onAction: () =>
                      context.push(Routes.slotNew(weekday: weekday)),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    Spacing.page,
                    Spacing.sm,
                    Spacing.page,
                    Spacing.xl,
                  ),
                  itemCount: occurrences.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: Spacing.md),
                  itemBuilder: (context, i) {
                    final o = occurrences[i];
                    final course = data.courses[o.slot.courseId];
                    if (course == null) return const SizedBox.shrink();
                    return SlotCard(
                      slot: o.slot,
                      course: course,
                      isNow: o.isOngoingAt(now),
                      clashesWith: [
                        for (final id
                            in data.clashes[o.slot.id] ?? const <int>[])
                          ?_courseOf(id),
                      ],
                      onTap: () => onSlotTap(o.slot),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Course? _courseOf(int slotId) {
    for (final s in data.slots) {
      if (s.id == slotId) return data.courses[s.courseId];
    }
    return null;
  }
}

/// Equal-width day selector: every day stays visible on a 360dp phone.
/// The selected day is filled and bold; today carries a dot and says
/// "today" to screen readers.
class _WeekdayBar extends StatelessWidget {
  const _WeekdayBar({
    required this.days,
    required this.selected,
    required this.today,
    required this.onSelected,
  });

  final List<int> days;
  final int selected;
  final int today;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Row(
      children: [
        for (final d in days)
          Expanded(
            child: Semantics(
              button: true,
              selected: d == selected,
              label: d == today
                  ? l10n.timetableTodayLabel(context.weekdayName(d))
                  : context.weekdayName(d),
              excludeSemantics: true,
              child: Material(
                color: d == selected
                    ? colors.primaryContainer
                    : Colors.transparent,
                borderRadius: Radii.mdAll,
                child: InkWell(
                  borderRadius: Radii.mdAll,
                  onTap: () => onSelected(d),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: Spacing.minTouchTarget,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            context.weekdayShort(d),
                            style: context.text.labelLarge?.copyWith(
                              fontWeight: d == selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: d == selected
                                  ? colors.onPrimaryContainer
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: Spacing.xxs),
                        Container(
                          width: Spacing.xs + Spacing.xxs,
                          height: Spacing.xs + Spacing.xxs,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: d == today
                                ? colors.primary
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
