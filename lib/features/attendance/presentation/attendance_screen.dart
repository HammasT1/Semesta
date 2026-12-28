import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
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
import 'package:taxila_one/features/attendance/presentation/attendance_providers.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/attendance_marker.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/safety_margin_strip.dart';
import 'package:taxila_one/features/courses/presentation/course_ui.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Attendance tab: mark today's classes in one tap, then every course
/// with its safety margin, most urgent first.
class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final courses = ref.watch(courseAttendanceProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navAttendance)),
      body: AsyncValueView(
        value: courses,
        onRetry: () => ref.invalidate(courseAttendanceProvider),
        data: (items) {
          if (items.isEmpty) {
            return StateView(
              icon: Icons.fact_check_outlined,
              title: l10n.attendanceNoCoursesTitle,
              message: l10n.attendanceNoCoursesHint,
              actionLabel: l10n.courseAdd,
              onAction: () => context.push(Routes.courseNew),
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              const padding = EdgeInsets.fromLTRB(
                Spacing.page,
                0,
                Spacing.page,
                Spacing.xl,
              );
              final courseList = _CourseList(items: items);
              if (constraints.maxWidth < Breakpoints.medium) {
                return ListView(
                  padding: padding,
                  children: [const _TodaySection(), courseList],
                );
              }
              return SingleChildScrollView(
                padding: padding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(child: _TodaySection()),
                    const SizedBox(width: Spacing.xl),
                    Expanded(child: courseList),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _TodaySection extends ConsumerWidget {
  const _TodaySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayAttendanceProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.attendanceToday),
        AsyncSection(
          value: today,
          onRetry: () => ref.invalidate(todayAttendanceProvider),
          data: (today) {
            if (!today.hasTimetable) {
              return InlineState(
                icon: Icons.calendar_view_week_outlined,
                message: l10n.attendanceNoTimetable,
                actionLabel: l10n.attendanceAddClasses,
                onAction: () => context.push(Routes.slotNew()),
              );
            }
            if (today.classes.isEmpty) {
              return InlineState(
                icon: Icons.event_available_outlined,
                message: l10n.attendanceNoClassesToday,
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.attendanceTodayHint,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                for (final item in today.classes) _TodayClassTile(item: item),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TodayClassTile extends ConsumerWidget {
  const _TodayClassTile({required this.item});

  final TodayClass item;

  Future<void> _mark(
    BuildContext context,
    WidgetRef ref,
    AttendanceStatus status,
  ) async {
    try {
      await ref
          .read(attendanceRepositoryProvider)
          .mark(
            courseId: item.course.id,
            date: item.occurrence.start,
            status: status,
            slotId: item.occurrence.slot.id,
          );
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slot = item.occurrence.slot;
    final room = slot.room.trim();
    final time = context.timeRange(slot.startMinute, slot.endMinute);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.course.displayName,
                  style: context.text.titleSmall,
                ),
              ),
              const SizedBox(width: Spacing.sm),
              SessionKindLabel(slot.kind),
            ],
          ),
          const SizedBox(height: Spacing.xxs),
          Text(
            room.isEmpty ? time : '$time · $room',
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Spacing.xs),
          AttendanceMarker(
            selected: item.record?.status,
            onSelected: (status) => _mark(context, ref, status),
          ),
        ],
      ),
    );
  }
}

class _CourseList extends StatelessWidget {
  const _CourseList({required this.items});

  final List<CourseAttendance> items;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.attendanceCourses),
        for (final (i, item) in items.indexed) ...[
          if (i > 0) const Divider(height: 1),
          _CourseRow(item: item),
        ],
        const SizedBox(height: Spacing.md),
        const EstimateNote(),
      ],
    );
  }
}

class _CourseRow extends StatelessWidget {
  const _CourseRow({required this.item});

  final CourseAttendance item;

  @override
  Widget build(BuildContext context) {
    final course = item.course;
    final tally = item.outlook.tally;
    return InkWell(
      onTap: () => context.push(Routes.attendanceCourse(course.id)),
      borderRadius: Radii.mdAll,
      child: Semantics(
        button: true,
        hint: context.l10n.attendanceOpenCourse(course.code),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Wrap: at large text sizes the tally moves under the title.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: Spacing.sm,
                children: [
                  Text(course.title, style: context.text.titleSmall),
                  if (tally.held > 0)
                    Text(
                      context.l10n.marginTally(tally.attended, tally.held),
                      style: context.text.bodySmall,
                    ),
                ],
              ),
              const SizedBox(height: Spacing.xs),
              SafetyMarginStrip(
                outlook: item.outlook,
                courseLabel: '${course.code} ${course.title}',
                dense: true,
                leading: Text(course.code, style: context.text.labelLarge),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
