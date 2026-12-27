import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/theme/palette.dart';
import 'package:taxila_one/core/theme/status_colors.dart';

/// WCAG 2.x contrast ratio.
double contrast(Color a, Color b) {
  double luminance(Color c) {
    double channel(double v) => v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * channel(c.r) +
        0.7152 * channel(c.g) +
        0.0722 * channel(c.b);
  }

  final la = luminance(a);
  final lb = luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  const text = 4.5; // AA, normal text
  const graphics = 3.0; // AA, non-text UI and large text

  for (final (name, scheme, status) in [
    ('light', AppPalette.light, StatusColors.light),
    ('dark', AppPalette.dark, StatusColors.dark),
  ]) {
    group('$name theme meets WCAG AA', () {
      final surfaces = {
        'surface': scheme.surface,
        'surfaceContainerLow': scheme.surfaceContainerLow,
        'surfaceContainerHighest': scheme.surfaceContainerHighest,
      };

      test('text on surfaces', () {
        for (final MapEntry(:key, :value) in surfaces.entries) {
          expect(
            contrast(scheme.onSurface, value),
            greaterThan(text),
            reason: key,
          );
          expect(
            contrast(scheme.onSurfaceVariant, value),
            greaterThan(text),
            reason: 'onSurfaceVariant on $key',
          );
          expect(
            contrast(scheme.primary, value),
            greaterThan(text),
            reason: 'primary on $key',
          );
        }
      });

      test('role pairs', () {
        for (final (fg, bg, label) in [
          (scheme.onPrimary, scheme.primary, 'onPrimary'),
          (
            scheme.onPrimaryContainer,
            scheme.primaryContainer,
            'onPrimaryContainer',
          ),
          (scheme.onSecondary, scheme.secondary, 'onSecondary'),
          (
            scheme.onSecondaryContainer,
            scheme.secondaryContainer,
            'onSecondaryContainer',
          ),
          (
            scheme.onTertiaryContainer,
            scheme.tertiaryContainer,
            'onTertiaryContainer',
          ),
          (scheme.onError, scheme.error, 'onError'),
          (scheme.onErrorContainer, scheme.errorContainer, 'onErrorContainer'),
          (scheme.onInverseSurface, scheme.inverseSurface, 'onInverseSurface'),
        ]) {
          expect(contrast(fg, bg), greaterThan(text), reason: label);
        }
      });

      test('outline is visible against the surface', () {
        expect(contrast(scheme.outline, scheme.surface), greaterThan(graphics));
      });

      test('status colors', () {
        for (final level in StatusLevel.values) {
          final tone = status.of(level);
          expect(
            contrast(tone.onContainer, tone.container),
            greaterThan(text),
            reason: '$level on container',
          );
          for (final MapEntry(:key, :value) in surfaces.entries) {
            expect(
              contrast(tone.foreground, value),
              greaterThan(text),
              reason: '$level foreground on $key',
            );
          }
        }
      });
    });
  }
}
