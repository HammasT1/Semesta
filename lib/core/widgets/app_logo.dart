import 'package:flutter/material.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/theme/typography.dart';

/// The app mark. Draws a neutral monogram until a logo asset is set in
/// [AppConfig.logoAssetPath].
class AppLogo extends StatelessWidget {
  const AppLogo({this.size = 72, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    const path = AppConfig.logoAssetPath;
    final mark = path != null
        ? Image.asset(path, width: size, height: size)
        : DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.primary,
              borderRadius: BorderRadius.circular(size * 0.28),
            ),
            child: SizedBox.square(
              dimension: size,
              child: Center(
                child: Text(
                  AppConfig.monogram,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontFamily: AppTypography.serif,
                    fontWeight: FontWeight.w700,
                    fontSize: size * 0.42,
                    color: context.colors.onPrimary,
                    height: 1,
                  ),
                ),
              ),
            ),
          );
    return Semantics(
      label: AppConfig.appName,
      image: true,
      child: ExcludeSemantics(child: mark),
    );
  }
}

/// Small "Demo" badge for app bars while demo data is shown.
class DemoBadge extends StatelessWidget {
  const DemoBadge({
    required this.label,
    required this.semanticLabel,
    super.key,
  });

  final String label;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: Radii.smAll,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.sm,
              vertical: Spacing.xxs,
            ),
            child: Text(
              label,
              style: context.text.labelMedium?.copyWith(
                color: colors.onSecondaryContainer,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
