import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/app_logo.dart';
import 'package:taxila_one/features/onboarding/presentation/onboarding_controller.dart';
import 'package:taxila_one/l10n/l10n.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final busy = ref.watch(onboardingControllerProvider).isLoading;

    ref.listen(onboardingControllerProvider, (_, next) {
      if (next.hasError && !next.isLoading) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.welcomeSeedFailed)));
      }
    });

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppLogo(),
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
                        : () => ref
                              .read(onboardingControllerProvider.notifier)
                              .startDemo(),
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
                  const SizedBox(height: Spacing.sm),
                  Text(
                    l10n.welcomeExploreDemoHint,
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(height: Spacing.xxl),
                  const Divider(),
                  _UnofficialNote(
                    title: l10n.unofficialProject,
                    detail: l10n.unofficialProjectDetail,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UnofficialNote extends StatelessWidget {
  const _UnofficialNote({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        Icons.info_outline,
        size: IconSizes.md,
        color: context.colors.onSurfaceVariant,
      ),
      const SizedBox(width: Spacing.sm),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.text.labelLarge),
            const SizedBox(height: Spacing.xxs),
            Text(detail, style: context.text.bodySmall),
          ],
        ),
      ),
    ],
  );
}
