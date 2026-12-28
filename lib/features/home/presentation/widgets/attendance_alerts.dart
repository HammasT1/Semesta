import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/status_colors.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/inline_state.dart';
import 'package:taxila_one/core/widgets/section_header.dart';
import 'package:taxila_one/features/attendance/presentation/attendance_providers.dart';
import 'package:taxila_one/features/attendance/presentation/attendance_ui.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/safety_margin_strip.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Answers "Am I safe on attendance?": the most urgent courses with their
/// safety margin, or a single all-clear line.
class AttendanceAlerts extends ConsumerWidget {
  const AttendanceAlerts({super.key});

  static const maxShown = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final attendance = ref.watch(courseAttendanceProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l10n.homeAttendanceSection,
          actionLabel: l10n.actionSeeAll,
          onAction: () => context.go(Routes.attendance),
        ),
        AsyncSection(
          value: attendance,
          onRetry: () => ref.invalidate(courseAttendanceProvider),
          data: (items) {
            if (items.isEmpty) {
              return InlineState(
                icon: Icons.fact_check_outlined,
                message: l10n.homeAttendanceNoCourses,
              );
            }
            final alerts = items
                .where(
                  (i) =>
                      i.outlook.level == StatusLevel.risk ||
                      i.outlook.level == StatusLevel.watch,
                )
                .take(maxShown)
                .toList();
            if (alerts.isEmpty) {
              final allEmpty = items.every(
                (i) => i.outlook.level == StatusLevel.neutral,
              );
              return InlineState(
                icon: allEmpty
                    ? Icons.fact_check_outlined
                    : Icons.check_circle_outline,
                message: allEmpty
                    ? l10n.homeAttendanceNothingMarked
                    : l10n.homeAttendanceAllSafe,
              );
            }
            return Column(
              children: [
                for (final item in alerts)
                  InkWell(
                    onTap: () =>
                        context.push(Routes.attendanceCourse(item.course.id)),
                    borderRadius: Radii.mdAll,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
                      child: SafetyMarginStrip(
                        outlook: item.outlook,
                        courseLabel: '${item.course.code} ${item.course.title}',
                        dense: true,
                        leading: Text(
                          item.course.code,
                          style: context.text.titleSmall,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
