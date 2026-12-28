import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/core/widgets/section_header.dart';
import 'package:taxila_one/features/onboarding/presentation/onboarding_controller.dart';
import 'package:taxila_one/l10n/l10n.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  Future<void> _useOwnData(BuildContext context, WidgetRef ref) async {
    try {
      final switched = await ref
          .read(onboardingControllerProvider.notifier)
          .switchToPersonal();
      if (!switched && context.mounted) {
        await context.push(Routes.profileSetupFromMore);
      } else if (context.mounted) {
        showMessageSnackBar(context, context.l10n.moreSwitchedToPersonal);
      }
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  Future<void> _exploreDemo(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(onboardingControllerProvider.notifier).startDemo();
      if (context.mounted) {
        showMessageSnackBar(context, context.l10n.moreSwitchedToDemo);
      }
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  Future<void> _resetDemo(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.moreResetDemoTitle,
      message: l10n.moreResetDemoMessage,
      confirmLabel: l10n.moreResetDemoConfirm,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(onboardingControllerProvider.notifier).resetDemo();
      if (context.mounted) showMessageSnackBar(context, l10n.moreDemoReset);
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isDemo = ref.watch(dataModeProvider) == DataMode.demo;
    final busy = ref.watch(onboardingControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navMore)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: Spacing.xl),
        children: [
          _Section(title: l10n.moreYourData),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(l10n.coursesTitle),
            subtitle: Text(l10n.moreCoursesHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.courses),
          ),
          ListTile(
            leading: const Icon(Icons.event_note_outlined),
            title: Text(l10n.deadlinesTitle),
            subtitle: Text(l10n.deadlinesHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.deadlines),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(l10n.profileEditTitle),
            subtitle: Text(l10n.moreProfileHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.profileEdit),
          ),
          _Section(title: l10n.moreDataMode),
          if (isDemo) ...[
            ListTile(
              leading: const Icon(Icons.phone_android_outlined),
              title: Text(l10n.welcomeUseOwn),
              subtitle: Text(l10n.moreUseOwnHint),
              enabled: !busy,
              onTap: () => _useOwnData(context, ref),
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt),
              title: Text(l10n.moreResetDemoTitle),
              subtitle: Text(l10n.moreResetDemoHint),
              enabled: !busy,
              onTap: () => _resetDemo(context, ref),
            ),
          ] else
            ListTile(
              leading: const Icon(Icons.slideshow_outlined),
              title: Text(l10n.welcomeExploreDemo),
              subtitle: Text(l10n.moreExploreDemoHint),
              enabled: !busy,
              onTap: () => _exploreDemo(context, ref),
            ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: Text(l10n.settingsTitle),
            subtitle: Text(l10n.settingsHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.settings),
          ),
          _Section(title: l10n.moreAboutSection),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.aboutTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.about),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Spacing.page),
    child: SectionHeader(title: title),
  );
}
