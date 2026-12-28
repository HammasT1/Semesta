import 'package:flutter/material.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/theme/typography.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/attendance/domain/attendance_calculator.dart';
import 'package:taxila_one/features/attendance/presentation/attendance_ui.dart';
import 'package:taxila_one/features/attendance/presentation/widgets/safety_margin_strip.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// "What if I attend 3 and miss 2?" Shows the projected safety margin.
/// Nothing is saved; the counts reset when the screen closes.
class WhatIfSimulator extends StatefulWidget {
  const WhatIfSimulator({
    required this.tally,
    required this.thresholdPercent,
    required this.watchBuffer,
    required this.courseLabel,
    super.key,
  });

  final AttendanceTally tally;
  final int thresholdPercent;
  final int watchBuffer;
  final String courseLabel;

  /// Upper bound per stepper: more than a whole term of classes.
  static const maxCount = 60;

  @override
  State<WhatIfSimulator> createState() => _WhatIfSimulatorState();
}

class _WhatIfSimulatorState extends State<WhatIfSimulator> {
  int _attend = 0;
  int _miss = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final changed = _attend + _miss > 0;
    final projected = AttendanceCalculator.whatIf(
      widget.tally,
      attend: _attend,
      miss: _miss,
      thresholdPercent: widget.thresholdPercent,
      watchBuffer: widget.watchBuffer,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.whatIfHint, style: context.text.bodyMedium),
        const SizedBox(height: Spacing.sm),
        _Stepper(
          label: l10n.whatIfAttend,
          value: _attend,
          onChanged: (v) => setState(() => _attend = v),
        ),
        _Stepper(
          label: l10n.whatIfMiss,
          value: _miss,
          onChanged: (v) => setState(() => _miss = v),
        ),
        const SizedBox(height: Spacing.sm),
        // Announced to screen readers whenever the projection changes.
        Semantics(
          liveRegion: true,
          child: changed
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.whatIfResult(
                        _attend,
                        _miss,
                        projected.percentText(),
                      ),
                      style: context.text.titleSmall,
                    ),
                    const SizedBox(height: Spacing.sm),
                    SafetyMarginStrip(
                      outlook: projected,
                      courseLabel: widget.courseLabel,
                    ),
                  ],
                )
              : Text(
                  l10n.whatIfNone,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
        ),
        if (changed)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: () => setState(() => _attend = _miss = 0),
              icon: const Icon(Icons.restart_alt),
              label: Text(l10n.whatIfReset),
            ),
          ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = l10n.whatIfCount(value);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            label: '$label $count',
            excludeSemantics: true,
            child: Text(label, style: context.text.labelLarge),
          ),
        ),
        IconButton(
          tooltip: l10n.whatIfDecrease(label),
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: Spacing.xl),
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: context.text.titleMedium?.tabular,
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.whatIfIncrease(label),
          onPressed: value < WhatIfSimulator.maxCount
              ? () => onChanged(value + 1)
              : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
