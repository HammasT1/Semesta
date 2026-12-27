import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/app_logo.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/features/onboarding/presentation/onboarding_controller.dart';
import 'package:taxila_one/features/onboarding/presentation/unofficial_note.dart';
import 'package:taxila_one/l10n/l10n.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  Future<void> _startDemo(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(onboardingControllerProvider.notifier).startDemo();
    } on Exception catch (e, stack) {
      if (context.mounted) showFailureSnackBar(context, e, stack);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final busy = ref.watch(onboardingControllerProvider).isLoading;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: AppLogo(),
                  ),
                  const SizedBox(height: Spacing.xl),
                  Text(AppConfig.appName, style: context.text.displaySmall),
                  const SizedBox(height: Spacing.sm),
                  Text(
                    l10n.welcomeTagline,
                    style: context.text.bodyLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: Spacing.xxl),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => context.push(Routes.profileSetup),
                    child: Text(l10n.welcomeUseOwn),
                  ),
                  const SizedBox(height: Spacing.xs),
                  Text(l10n.welcomeUseOwnHint, style: context.text.bodySmall),
                  const SizedBox(height: Spacing.lg),
                  OutlinedButton(
                    onPressed: busy ? null : () => _startDemo(context, ref),
                    child: busy
                        ? SizedBox.square(
                            dimension: IconSizes.md,
                            child: CircularProgressIndicator(
                              strokeWidth: Strokes.bold,
                              semanticsLabel: l10n.stateLoading,
                            ),
                          )
                        : Text(l10n.welcomeExploreDemo),
                  ),
                  const SizedBox(height: Spacing.xs),
                  Text(
                    l10n.welcomeExploreDemoHint,
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(height: Spacing.xxl),
                  const Divider(),
                  const UnofficialNote(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
