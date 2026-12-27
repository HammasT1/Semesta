import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/app_logo.dart';
import 'package:taxila_one/core/widgets/async_value_view.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/attendance/presentation/attendance_providers.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/safety_margin_strip.dart';
import 'package:taxila_one/features/profile/presentation/profile_providers.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Phase A home: profile header and per-course safety margins. The full
/// dashboard (next class, deadlines, CGPA) arrives in phase B.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(profileProvider).value;
    final isDemo = ref.watch(dataModeProvider) == DataMode.demo;
    final attendance = ref.watch(courseAttendanceProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          profile == null ? l10n.navHome : l10n.homeGreeting(profile.name),
        ),
        actions: [
          if (isDemo)
            Padding(
              padding: const EdgeInsets.only(right: Spacing.lg),
              child: DemoBadge(
                label: l10n.demoBadge,
                semanticLabel: l10n.demoBadgeSemantics,
              ),
            ),
        ],
      ),
      body: AsyncValueView(
        value: attendance,
        onRetry: () => ref.invalidate(courseAttendanceProvider),
        data: (items) {
          if (items.isEmpty) {
            return StateView(
              icon: Icons.menu_book_outlined,
              title: l10n.coursesEmptyTitle,
              message: l10n.coursesEmptyMessage,
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              Spacing.page,
              0,
              Spacing.page,
              Spacing.xl,
            ),
            children: [
              if (profile != null)
                Text(
                  l10n.homeSemester(profile.department, profile.semester),
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: Spacing.lg),
              Text(l10n.homeAttendanceSection, style: context.text.titleLarge),
              const SizedBox(height: Spacing.md),
              for (final item in items) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.course.code} · ${item.course.title}',
                          style: context.text.titleMedium,
                        ),
                        const SizedBox(height: Spacing.md),
                        SafetyMarginStrip(
                          outlook: item.outlook,
                          courseLabel:
                              '${item.course.code} ${item.course.title}',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Spacing.md),
              ],
              Text(l10n.estimateDisclaimer, style: context.text.bodySmall),
            ],
          );
        },
      ),
    );
  }
}
