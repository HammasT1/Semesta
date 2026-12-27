import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/app/shell/app_shell.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/widgets/pending_screen.dart';
import 'package:taxila_one/features/home/presentation/home_screen.dart';
import 'package:taxila_one/features/onboarding/presentation/welcome_screen.dart';
import 'package:taxila_one/l10n/l10n.dart';

part 'router.g.dart';

abstract final class Routes {
  static const welcome = '/welcome';
  static const home = '/home';
  static const timetable = '/timetable';
  static const attendance = '/attendance';
  static const grades = '/grades';
  static const more = '/more';
}

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  // Re-run redirects when onboarding state changes, without rebuilding
  // the router (which would reset navigation).
  final onboarded = ValueNotifier<bool>(
    ref.read(appSettingsControllerProvider).isOnboarded,
  );
  ref
    ..listen(
      appSettingsControllerProvider.select((s) => s.isOnboarded),
      (_, next) => onboarded.value = next,
    )
    ..onDispose(onboarded.dispose);

  final router = GoRouter(
    initialLocation: Routes.home,
    refreshListenable: onboarded,
    redirect: (context, state) {
      final atWelcome = state.matchedLocation.startsWith(Routes.welcome);
      if (!onboarded.value) return atWelcome ? null : Routes.welcome;
      if (atWelcome) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.timetable,
                builder: (context, state) =>
                    PendingScreen(title: context.l10n.navTimetable),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.attendance,
                builder: (context, state) =>
                    PendingScreen(title: context.l10n.navAttendance),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.grades,
                builder: (context, state) =>
                    PendingScreen(title: context.l10n.navGrades),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.more,
                builder: (context, state) =>
                    PendingScreen(title: context.l10n.navMore),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}
