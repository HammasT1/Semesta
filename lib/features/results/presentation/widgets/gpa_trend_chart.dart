import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:taxila_one/core/numbers.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/motion.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/features/results/domain/gpa_calculator.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// SGPA and CGPA by semester. The two series differ in line style (solid
/// vs dashed) and marker shape (circle vs square), not just color, and
/// the legend names them. Screen readers get every value as text.
class GpaTrendChart extends StatelessWidget {
  const GpaTrendChart({
    required this.semesters,
    required this.maxPoints,
    super.key,
  });

  final List<SemesterGpa> semesters;
  final double maxPoints;

  static const double height = 200;
  static const List<int> _dash = [6, 4];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final sgpaColor = colors.primary;
    final cgpaColor = colors.tertiary;
    final description = [
      for (final s in semesters)
        l10n.resultsTrendSemantics(
          s.semester,
          NumberText.gpa(s.sgpa),
          NumberText.gpa(s.cgpa),
        ),
    ].join('. ');

    LineChartBarData series(
      double Function(SemesterGpa) value,
      Color color, {
      required bool dashed,
    }) => LineChartBarData(
      spots: [
        for (final s in semesters) FlSpot(s.semester.toDouble(), value(s)),
      ],
      color: color,
      barWidth: Strokes.bold,
      dashArray: dashed ? _dash : null,
      dotData: FlDotData(
        getDotPainter: (spot, _, _, _) => dashed
            ? FlDotSquarePainter(color: color, size: Spacing.sm, strokeWidth: 0)
            : FlDotCirclePainter(color: color, radius: Spacing.xs),
      ),
    );

    final labelStyle = context.text.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final first = semesters.first.semester.toDouble();
    final last = semesters.last.semester.toDouble();
    final chart = LineChart(
      LineChartData(
        minX: first - 0.3,
        maxX: last + 0.3,
        minY: 0,
        maxY: maxPoints,
        lineBarsData: [
          series((s) => s.sgpa, sgpaColor, dashed: false),
          series((s) => s.cgpa, cgpaColor, dashed: true),
        ],
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (_) => FlLine(
            color: colors.outlineVariant,
            strokeWidth: Strokes.hairline,
          ),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: Spacing.xl,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(value.toInt().toString(), style: labelStyle),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            axisNameWidget: Text(l10n.resultsTrendSemester, style: labelStyle),
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: Spacing.xl,
              getTitlesWidget: (value, meta) {
                // Only whole semesters, not the padding at either end.
                if (value != value.roundToDouble() ||
                    value < first ||
                    value > last) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(value.toInt().toString(), style: labelStyle),
                );
              },
            ),
          ),
        ),
      ),
      duration: Motion.of(context, Motion.long),
      curve: Motion.standard,
    );

    return Semantics(
      container: true,
      label: '${l10n.resultsTrendTitle}. $description',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: Spacing.lg,
              runSpacing: Spacing.xs,
              children: [
                _LegendItem(
                  label: l10n.gpaSgpa,
                  color: sgpaColor,
                  dashed: false,
                ),
                _LegendItem(
                  label: l10n.homeCgpa,
                  color: cgpaColor,
                  dashed: true,
                ),
              ],
            ),
            const SizedBox(height: Spacing.sm),
            SizedBox(height: height, child: chart),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.color,
    required this.dashed,
  });

  final String label;
  final Color color;
  final bool dashed;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CustomPaint(
        size: const Size(Spacing.xl, Spacing.md),
        painter: _LegendPainter(color: color, dashed: dashed),
      ),
      const SizedBox(width: Spacing.xs),
      Text(label, style: context.text.labelMedium),
    ],
  );
}

class _LegendPainter extends CustomPainter {
  _LegendPainter({required this.color, required this.dashed});

  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = Strokes.bold;
    final y = size.height / 2;
    if (dashed) {
      const dash = 6.0;
      const gap = 4.0;
      for (var x = 0.0; x < size.width; x += dash + gap) {
        canvas.drawLine(Offset(x, y), Offset(x + dash, y), paint);
      }
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(size.width / 2, y),
          width: Spacing.sm,
          height: Spacing.sm,
        ),
        paint,
      );
    } else {
      canvas
        ..drawLine(Offset(0, y), Offset(size.width, y), paint)
        ..drawCircle(Offset(size.width / 2, y), Spacing.xs, paint);
    }
  }

  @override
  bool shouldRepaint(_LegendPainter old) =>
      old.color != color || old.dashed != dashed;
}
