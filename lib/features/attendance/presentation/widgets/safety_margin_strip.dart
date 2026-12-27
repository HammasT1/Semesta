import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/motion.dart';
import 'package:taxila_one/core/theme/status_colors.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/theme/typography.dart';
import 'package:taxila_one/core/widgets/status_label.dart';
import 'package:taxila_one/features/attendance/domain/attendance_calculator.dart';
import 'package:taxila_one/features/attendance/presentation/attendance_ui.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// The attendance "safety margin": a ruler with the minimum-attendance
/// line in the middle.
///
/// * Filled beads to the right of the line are classes the student can
///   still miss.
/// * Hollow rings to the left are classes they must attend to get back
///   above the minimum.
/// * Small dots are the rest of the ruler.
///
/// Shape and side carry the meaning; color repeats it, and a text line
/// says it in words. Used on Home, in the attendance list and in course
/// details so students learn to read it once.
class SafetyMarginStrip extends StatelessWidget {
  const SafetyMarginStrip({
    required this.outlook,
    required this.courseLabel,
    this.dense = false,
    this.leading,
    super.key,
  });

  final AttendanceOutlook outlook;

  /// Used in the screen-reader description, e.g. "CS-303 Operating Systems".
  final String courseLabel;

  /// Compact variant for lists.
  final bool dense;

  /// Shown before the ruler in the dense variant, e.g. the course code.
  final Widget? leading;

  /// Signed margin: positive = classes that can be missed, negative =
  /// classes that must be attended.
  double get _signedMargin => switch (outlook.standing) {
    AttendanceStanding.atRisk => -(outlook.mustAttend ?? 0).toDouble(),
    AttendanceStanding.unrecoverable => double.negativeInfinity,
    AttendanceStanding.noClasses => 0,
    AttendanceStanding.safe ||
    AttendanceStanding.watch => outlook.canMiss.toDouble(),
  };

  String _semantics(BuildContext context) {
    final l10n = context.l10n;
    if (outlook.standing == AttendanceStanding.noClasses) {
      return l10n.marginSemanticsNoClasses(
        courseLabel,
        outlook.thresholdPercent,
      );
    }
    return l10n.marginSemantics(
      courseLabel,
      StatusLabel.textFor(context, outlook.level),
      outlook.percentText(),
      outlook.tally.attended,
      outlook.tally.held,
      outlook.advice(context),
      outlook.thresholdPercent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final level = outlook.level;
    final tone = context.status.of(level);
    final textTheme = context.text;
    final ruler = _AnimatedRuler(
      signedMargin: _signedMargin,
      tone: tone,
      height: dense ? 16 : 28,
    );
    final advice = Text(
      outlook.advice(context),
      style: (dense ? textTheme.bodyMedium : textTheme.titleMedium)?.copyWith(
        color: context.colors.onSurface,
      ),
    );
    final percent = Text(
      l10n.marginPercent(outlook.percentText()),
      style: (dense ? textTheme.titleMedium : textTheme.headlineSmall)?.tabular,
    );

    final Widget content;
    if (dense) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (leading case final leading?)
            Row(
              children: [
                leading,
                const SizedBox(width: Spacing.md),
                Expanded(child: ruler),
              ],
            )
          else
            ruler,
          const SizedBox(height: Spacing.xs),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [StatusLabel(level), advice],
          ),
        ],
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wrap, not Row: at large text sizes the percentage moves under
          // the label instead of squeezing it.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Spacing.md,
            runSpacing: Spacing.xs,
            children: [StatusLabel(level), percent],
          ),
          const SizedBox(height: Spacing.sm),
          ruler,
          const SizedBox(height: Spacing.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: Spacing.md,
            runSpacing: Spacing.xs,
            children: [
              advice,
              Text(
                l10n.marginThreshold(outlook.thresholdPercent),
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ],
      );
    }
    return Semantics(
      container: true,
      label: _semantics(context),
      child: ExcludeSemantics(child: content),
    );
  }
}

class _AnimatedRuler extends StatelessWidget {
  const _AnimatedRuler({
    required this.signedMargin,
    required this.tone,
    required this.height,
  });

  final double signedMargin;
  final StatusTone tone;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Infinity cannot be tweened; the painter fills the deficit side.
    final target = signedMargin.isInfinite ? -1000.0 : signedMargin;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: target),
      duration: Motion.of(context, Motion.long),
      curve: Motion.standard,
      builder: (context, value, _) => CustomPaint(
        size: Size.fromHeight(height),
        painter: _RulerPainter(
          margin: value,
          markColor: tone.foreground,
          trackColor: colors.outlineVariant,
          lineColor: colors.onSurface,
        ),
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter({
    required this.margin,
    required this.markColor,
    required this.trackColor,
    required this.lineColor,
  });

  final double margin;
  final Color markColor;
  final Color trackColor;
  final Color lineColor;

  static const double pitch = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final centerX = size.width / 2;
    final radius = math.min(4.5, size.height / 4);
    final perSide = math.max(1, ((size.width / 2 - pitch / 2) / pitch).floor());

    final track = Paint()..color = trackColor;
    final fill = Paint()..color = markColor;
    final ring = Paint()
      ..color = markColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = Strokes.regular;

    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()
        ..color = trackColor
        ..strokeWidth = Strokes.hairline,
    );

    for (var i = 1; i <= perSide; i++) {
      final dx = i * pitch;
      // Right side: classes that can be missed.
      final right = Offset(centerX + dx, midY);
      final rightAmount = (margin - (i - 1)).clamp(0.0, 1.0);
      _mark(canvas, right, radius, rightAmount, fill, track, hollow: false);
      // Left side: classes that must be attended.
      final left = Offset(centerX - dx, midY);
      final leftAmount = (-margin - (i - 1)).clamp(0.0, 1.0);
      _mark(canvas, left, radius, leftAmount, ring, track, hollow: true);
    }

    // The minimum-attendance line.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centerX, midY),
          width: Strokes.bold,
          height: size.height,
        ),
        const Radius.circular(Strokes.bold),
      ),
      Paint()..color = lineColor,
    );
  }

  void _mark(
    Canvas canvas,
    Offset center,
    double radius,
    double amount,
    Paint active,
    Paint track, {
    required bool hollow,
  }) {
    if (amount <= 0) {
      canvas.drawCircle(center, radius * 0.4, track);
      return;
    }
    canvas.drawCircle(
      center,
      hollow ? radius - Strokes.regular / 2 : radius * (0.4 + 0.6 * amount),
      Paint()
        ..color = active.color.withValues(alpha: amount)
        ..style = active.style
        ..strokeWidth = active.strokeWidth,
    );
  }

  @override
  bool shouldRepaint(_RulerPainter old) =>
      old.margin != margin ||
      old.markColor != markColor ||
      old.trackColor != trackColor ||
      old.lineColor != lineColor;
}
