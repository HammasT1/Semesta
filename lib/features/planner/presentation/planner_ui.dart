import 'package:flutter/material.dart';
import 'package:taxila_one/core/numbers.dart';
import 'package:taxila_one/core/theme/status_colors.dart';
import 'package:taxila_one/core/widgets/status_label.dart';
import 'package:taxila_one/features/planner/domain/grade_planner.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/l10n/l10n.dart';

extension AssessmentComponentUi on AssessmentComponent {
  String label(BuildContext context) => switch (this) {
    AssessmentComponent.quiz => context.l10n.componentQuiz,
    AssessmentComponent.assignment => context.l10n.componentAssignment,
    AssessmentComponent.mid => context.l10n.componentMid,
    AssessmentComponent.lab => context.l10n.componentLab,
    AssessmentComponent.finalExam => context.l10n.componentFinal,
  };
}

extension FinalNeedUi on FinalNeed {
  StatusLevel get level => switch (this) {
    FinalSecured() => StatusLevel.safe,
    FinalNeeded() => StatusLevel.watch,
    FinalImpossible() => StatusLevel.risk,
  };

  String text(BuildContext context) => switch (this) {
    FinalSecured() => context.l10n.planSecured,
    FinalNeeded(:final percent) => context.l10n.planNeedPercent(
      // Round up: 62.01% needed means 62.1% is the honest minimum. The
      // small offset keeps float noise (62.0000001) from adding 0.1.
      NumberText.percent((percent * 10 - 1e-6).ceil() / 10),
    ),
    FinalImpossible() => context.l10n.planImpossible,
  };

  Widget label(BuildContext context) => StatusLabel(level, text: text(context));
}
