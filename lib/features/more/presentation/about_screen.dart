import 'package:flutter/material.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/app_logo.dart';
import 'package:taxila_one/features/onboarding/presentation/unofficial_note.dart';
import 'package:taxila_one/l10n/l10n.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Spacing.page),
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: AppLogo(size: 56),
          ),
          const SizedBox(height: Spacing.lg),
          Text(AppConfig.appName, style: context.text.headlineMedium),
          const SizedBox(height: Spacing.sm),
          Text(l10n.welcomeTagline, style: context.text.bodyLarge),
          const SizedBox(height: Spacing.xl),
          const UnofficialNote(),
          const SizedBox(height: Spacing.lg),
          _Point(icon: Icons.lock_outline, text: l10n.aboutPrivacy),
          _Point(icon: Icons.rule_outlined, text: l10n.aboutPolicy),
          const SizedBox(height: Spacing.lg),
          OutlinedButton.icon(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: AppConfig.appName,
            ),
            icon: const Icon(Icons.description_outlined),
            label: Text(l10n.aboutLicences),
          ),
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(
            icon,
            size: IconSizes.md,
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(child: Text(text, style: context.text.bodyMedium)),
      ],
    ),
  );
}
