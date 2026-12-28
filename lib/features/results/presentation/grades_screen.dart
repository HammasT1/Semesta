import 'package:flutter/material.dart';
import 'package:taxila_one/features/planner/presentation/planner_tab.dart';
import 'package:taxila_one/features/results/presentation/results_tab.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Grades tab: past results and this semester's planner.
class GradesScreen extends StatelessWidget {
  const GradesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.navGrades),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.gradesTabResults),
              Tab(text: l10n.gradesTabPlanner),
            ],
          ),
        ),
        body: const TabBarView(children: [ResultsTab(), PlannerTab()]),
      ),
    );
  }
}
