import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/notifications/notification_providers.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/time/formatters.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/section_header.dart';
import 'package:taxila_one/features/backup/presentation/data_controller.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_reminders.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/timetable/presentation/widgets/class_reminder_sheet.dart';
import 'package:taxila_one/l10n/l10n.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(appSettingsControllerProvider);
    final busy = ref.watch(dataControllerProvider).isLoading;
    final policy = ref.watch(academicPolicyProvider).value;
    final modeName = settings.dataMode == DataMode.demo
        ? l10n.dataModeDemo
        : l10n.dataModePersonal;
    final controller = ref.read(appSettingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Spacing.maxContentWidth),
          child: ListView(
            padding: const EdgeInsets.only(bottom: Spacing.xl),
            children: [
              _Section(l10n.settingsAppearance),
              RadioGroup<ThemePreference>(
                groupValue: settings.theme,
                onChanged: (theme) async {
                  if (theme == null) return;
                  try {
                    await controller.setTheme(theme);
                  } on Exception catch (e, stack) {
                    if (context.mounted) showFailureSnackBar(context, e, stack);
                  }
                },
                child: Column(
                  children: [
                    for (final (theme, label, icon) in [
                      (
                        ThemePreference.system,
                        l10n.themeSystem,
                        Icons.brightness_auto_outlined,
                      ),
                      (
                        ThemePreference.light,
                        l10n.themeLight,
                        Icons.light_mode_outlined,
                      ),
                      (
                        ThemePreference.dark,
                        l10n.themeDark,
                        Icons.dark_mode_outlined,
                      ),
                    ])
                      RadioListTile<ThemePreference>(
                        value: theme,
                        title: Text(label),
                        secondary: Icon(icon),
                      ),
                  ],
                ),
              ),
              _Section(l10n.settingsNotifications),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: Text(l10n.settingsClassReminders),
                subtitle: Text(
                  settings.classReminders
                      ? l10n.settingsClassRemindersOn(
                          l10n.durationMinutes(
                            settings.classReminderLeadMinutes,
                          ),
                        )
                      : l10n.settingsOff,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showClassReminderSheet(context),
              ),
              const _DeadlineReminderTile(),
              _Section(l10n.settingsRules),
              ListTile(
                leading: const Icon(Icons.rule_outlined),
                title: Text(l10n.settingsPolicy),
                subtitle: policy == null
                    ? null
                    : Text(
                        l10n.settingsPolicyHint(policy.minAttendancePercent),
                      ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(Routes.policyEditor),
              ),
              _Section(l10n.settingsData),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.page),
                child: Text(
                  l10n.settingsModeNote(modeName),
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.upload_file_outlined),
                title: Text(l10n.settingsBackup),
                subtitle: Text(l10n.settingsBackupHint),
                enabled: !busy,
                onTap: () => _backup(context, ref),
              ),
              ListTile(
                leading: const Icon(Icons.settings_backup_restore),
                title: Text(l10n.settingsRestore),
                subtitle: Text(l10n.settingsRestoreHint),
                enabled: !busy,
                onTap: () => _restore(context, ref, modeName),
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_forever_outlined,
                  color: context.colors.error,
                ),
                title: Text(
                  l10n.settingsDeleteAll,
                  style: TextStyle(color: context.colors.error),
                ),
                subtitle: Text(l10n.settingsDeleteAllHint),
                enabled: !busy,
                onTap: () => _deleteAll(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _backup(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(dataControllerProvider.notifier)
          .backup(subject: context.l10n.backupSubject(AppConfig.appName));
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    String modeName,
  ) async {
    final l10n = context.l10n;
    final controller = ref.read(dataControllerProvider.notifier);
    try {
      final data = await controller.pickBackup();
      if (data == null || !context.mounted) return;
      final confirmed = await showConfirmDialog(
        context,
        title: l10n.restoreConfirmTitle,
        message: l10n.restoreConfirmMessage(
          modeName,
          context.longDate(data.exportedAt),
        ),
        confirmLabel: l10n.restoreConfirm,
        destructive: true,
      );
      if (!confirmed) return;
      await controller.restore(data);
      if (context.mounted) showMessageSnackBar(context, l10n.restoreDone);
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.deleteAllTitle,
      message: l10n.deleteAllMessage,
      confirmLabel: l10n.deleteAllConfirm,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      // The router then leaves for the welcome screen.
      await ref.read(dataControllerProvider.notifier).deleteAll();
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }
}

class _DeadlineReminderTile extends ConsumerWidget {
  const _DeadlineReminderTile();

  Future<void> _set(BuildContext context, WidgetRef ref, bool on) async {
    try {
      if (on) {
        final gateway = ref.read(notificationGatewayProvider);
        if (!await gateway.isPermitted()) await gateway.requestPermission();
      }
      await ref
          .read(appSettingsControllerProvider.notifier)
          .setDeadlineReminders(enabled: on);
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  Future<void> _allow(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(notificationGatewayProvider).requestPermission();
      ref.invalidate(deadlineReminderSyncProvider);
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final on = ref.watch(
      appSettingsControllerProvider.select((s) => s.deadlineReminders),
    );
    final sync = ref.watch(deadlineReminderSyncProvider).value;
    final status = switch (sync?.status) {
      DeadlineReminderStatus.scheduled => l10n.settingsDeadlineScheduled(
        sync!.count,
      ),
      DeadlineReminderStatus.none => l10n.settingsDeadlineNone,
      DeadlineReminderStatus.blocked => l10n.settingsNotificationsBlocked,
      DeadlineReminderStatus.off || null => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.event_note_outlined),
          title: Text(l10n.settingsDeadlineReminders),
          subtitle: Text(
            [l10n.settingsDeadlineRemindersHint, ?status].join(' '),
          ),
          value: on,
          onChanged: (v) => _set(context, ref, v),
        ),
        if (on && sync?.status == DeadlineReminderStatus.blocked)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.page),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => _allow(context, ref),
                child: Text(l10n.settingsAllowNotifications),
              ),
            ),
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Spacing.page),
    child: SectionHeader(title: title),
  );
}
