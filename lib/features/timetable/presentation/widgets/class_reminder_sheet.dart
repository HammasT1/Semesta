import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/core/notifications/notification_providers.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/inline_state.dart';
import 'package:taxila_one/features/timetable/presentation/class_reminders.dart';
import 'package:taxila_one/l10n/l10n.dart';

Future<void> showClassReminderSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const ClassReminderSheet(),
    );

class ClassReminderSheet extends ConsumerWidget {
  const ClassReminderSheet({super.key});

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool on) async {
    try {
      if (on) {
        final gateway = ref.read(notificationGatewayProvider);
        // Ask only when the student opts in. If they decline, reminders
        // stay "on" but blocked, and the sheet explains how to fix it;
        // they start working on their own once permission is granted.
        if (!await gateway.isPermitted()) await gateway.requestPermission();
      }
      await ref
          .read(appSettingsControllerProvider.notifier)
          .setClassReminders(enabled: on);
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  Future<void> _retryPermission(WidgetRef ref) async {
    await ref.read(notificationGatewayProvider).requestPermission();
    ref.invalidate(classReminderSyncProvider);
  }

  Future<void> _allowExact(WidgetRef ref) async {
    await ref.read(notificationGatewayProvider).requestExactPermission();
    ref.invalidate(classReminderSyncProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(appSettingsControllerProvider);
    final sync = ref.watch(classReminderSyncProvider);
    final foreignZone = ref.watch(foreignDeviceTimeZoneProvider);
    final on = settings.classReminders;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Spacing.page,
          0,
          Spacing.page,
          Spacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.reminderSheetTitle,
                style: context.text.titleLarge,
              ),
            ),
            const SizedBox(height: Spacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.reminderToggle),
              subtitle: Text(l10n.reminderToggleHint),
              value: on,
              onChanged: (v) => _toggle(context, ref, v),
            ),
            if (on) ...[
              const SizedBox(height: Spacing.sm),
              Text(l10n.reminderLead, style: context.text.labelLarge),
              const SizedBox(height: Spacing.sm),
              // Chips wrap at large text sizes; a segmented button would
              // overflow at 360dp and 200% text.
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.sm,
                children: [
                  for (final m in AppSettings.reminderLeadOptions)
                    ChoiceChip(
                      label: Text(l10n.durationMinutes(m)),
                      selected: settings.classReminderLeadMinutes == m,
                      onSelected: (_) => ref
                          .read(appSettingsControllerProvider.notifier)
                          .setClassReminderLead(m),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.md),
              AsyncSection(
                value: sync,
                onRetry: () => ref.invalidate(classReminderSyncProvider),
                data: (state) => switch (state.status) {
                  ClassReminderStatus.off => const SizedBox.shrink(),
                  ClassReminderStatus.blocked => InlineState(
                    icon: Icons.notifications_off_outlined,
                    message: l10n.reminderBlocked,
                    actionLabel: l10n.stateRetry,
                    onAction: () => _retryPermission(ref),
                  ),
                  ClassReminderStatus.scheduled => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InlineState(
                        icon: Icons.notifications_active_outlined,
                        message: state.count == 0
                            ? l10n.reminderNoClasses
                            : l10n.reminderScheduled(state.count),
                      ),
                      if (!state.exact && state.count > 0)
                        InlineState(
                          icon: Icons.schedule,
                          message: l10n.reminderInexact,
                          actionLabel: l10n.reminderAllowExact,
                          onAction: () => _allowExact(ref),
                        ),
                    ],
                  ),
                },
              ),
            ],
            const SizedBox(height: Spacing.sm),
            Text(
              foreignZone == null
                  ? l10n.reminderTimeZone(AppConfig.timeZone)
                  : l10n.reminderForeignTimeZone(
                      foreignZone,
                      AppConfig.timeZone,
                    ),
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
