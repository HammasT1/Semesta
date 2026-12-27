import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/core/time/ticker.dart';
import 'package:taxila_one/core/widgets/app_logo.dart';
import 'package:taxila_one/features/home/presentation/widgets/attendance_alerts.dart';
import 'package:taxila_one/features/home/presentation/widgets/cgpa_snapshot.dart';
import 'package:taxila_one/features/home/presentation/widgets/next_class_card.dart';
import 'package:taxila_one/features/home/presentation/widgets/upcoming_deadlines.dart';
import 'package:taxila_one/features/profile/presentation/profile_providers.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// The daily dashboard. On a normal phone the next class, attendance
/// alerts and upcoming deadlines are visible without scrolling; the CGPA
/// snapshot sits just below.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(profileProvider).value;
    final isDemo = ref.watch(dataModeProvider) == DataMode.demo;
    final now =
        ref.watch(minuteTickerProvider).value ?? ref.read(clockProvider)();

    final subtitle = [
      context.longDate(now),
      if (profile != null) l10n.homeSemesterShort(profile.semester),
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          profile == null ? l10n.navHome : l10n.homeGreeting(profile.name),
          overflow: TextOverflow.ellipsis,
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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= Breakpoints.medium;
          final header = Text(
            subtitle,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          );
          const padding = EdgeInsets.fromLTRB(
            Spacing.page,
            0,
            Spacing.page,
            Spacing.xl,
          );
          if (!wide) {
            return ListView(
              padding: padding,
              children: [
                header,
                const SizedBox(height: Spacing.md),
                const NextClassCard(),
                const AttendanceAlerts(),
                const UpcomingDeadlines(),
                const SizedBox(height: Spacing.md),
                const CgpaSnapshot(),
              ],
            );
          }
          return SingleChildScrollView(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const SizedBox(height: Spacing.md),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [NextClassCard(), AttendanceAlerts()],
                      ),
                    ),
                    SizedBox(width: Spacing.xl),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [CgpaSnapshot(), UpcomingDeadlines()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
