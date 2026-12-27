import 'package:flutter/material.dart';

/// Type scale: Source Serif 4 for display and headline roles (numbers and
/// page titles carry the "academic" voice), Inter for everything people
/// read and tap. Sizes follow the Material 3 scale so text scaling behaves
/// predictably.
abstract final class AppTypography {
  static const String serif = 'SourceSerif4';
  static const String sans = 'Inter';

  /// Tabular figures keep columns of numbers and countdowns from jittering.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextTheme textTheme(Color onSurface, Color onSurfaceVariant) {
    TextStyle serifStyle(double size, double height, FontWeight weight) =>
        TextStyle(
          fontFamily: serif,
          fontSize: size,
          height: height / size,
          fontWeight: weight,
          color: onSurface,
          letterSpacing: 0,
        );
    TextStyle sansStyle(
      double size,
      double height,
      FontWeight weight, {
      double letterSpacing = 0,
      Color? color,
    }) => TextStyle(
      fontFamily: sans,
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      color: color ?? onSurface,
    );

    return TextTheme(
      displayLarge: serifStyle(57, 64, FontWeight.w600),
      displayMedium: serifStyle(45, 52, FontWeight.w600),
      displaySmall: serifStyle(36, 44, FontWeight.w600),
      headlineLarge: serifStyle(32, 40, FontWeight.w600),
      headlineMedium: serifStyle(28, 36, FontWeight.w600),
      headlineSmall: serifStyle(24, 32, FontWeight.w600),
      titleLarge: serifStyle(22, 28, FontWeight.w600),
      titleMedium: sansStyle(16, 24, FontWeight.w600, letterSpacing: 0.1),
      titleSmall: sansStyle(14, 20, FontWeight.w600, letterSpacing: 0.1),
      bodyLarge: sansStyle(16, 24, FontWeight.w400),
      bodyMedium: sansStyle(14, 20, FontWeight.w400),
      bodySmall: sansStyle(12, 16, FontWeight.w400, color: onSurfaceVariant),
      labelLarge: sansStyle(14, 20, FontWeight.w600, letterSpacing: 0.1),
      labelMedium: sansStyle(12, 16, FontWeight.w500, letterSpacing: 0.4),
      labelSmall: sansStyle(11, 16, FontWeight.w500, letterSpacing: 0.5),
    );
  }
}

extension NumericText on TextStyle {
  /// Same style with tabular figures, for numbers that change or align.
  TextStyle get tabular => copyWith(fontFeatures: AppTypography.tabular);
}
