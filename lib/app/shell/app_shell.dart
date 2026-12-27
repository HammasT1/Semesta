import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Tab scaffold: bottom navigation bar on phones, navigation rail on
/// tablets and landscape (>= [Breakpoints.medium]).
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _select(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final destinations = [
      (Icons.today_outlined, Icons.today, l10n.navHome),
      (
        Icons.calendar_view_week_outlined,
        Icons.calendar_view_week,
        l10n.navTimetable,
      ),
      (Icons.fact_check_outlined, Icons.fact_check, l10n.navAttendance),
      (Icons.school_outlined, Icons.school, l10n.navGrades),
      (Icons.more_horiz, Icons.more_horiz, l10n.navMore),
    ];
    final width = MediaQuery.sizeOf(context).width;

    if (width < Breakpoints.medium) {
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: MediaQuery.withClampedTextScaling(
          maxScaleFactor: Spacing.maxNavLabelScale,
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _select,
            destinations: [
              for (final (icon, selected, label) in destinations)
                NavigationDestination(
                  icon: Icon(icon),
                  selectedIcon: Icon(selected),
                  label: label,
                ),
            ],
          ),
        ),
      );
    }

    final extended = width >= Breakpoints.expanded;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _select,
              extended: extended,
              labelType: extended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              destinations: [
                for (final (icon, selected, label) in destinations)
                  NavigationRailDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: Text(label),
                  ),
              ],
            ),
            const VerticalDivider(width: Strokes.hairline),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: Spacing.maxContentWidth,
                  ),
                  child: navigationShell,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
