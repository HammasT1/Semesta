import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/app/shell/app_shell.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/features/attendance/presentation/attendance_screen.dart';
import 'package:taxila_one/features/attendance/presentation/course_attendance_screen.dart';
import 'package:taxila_one/features/courses/presentation/course_form_screen.dart';
import 'package:taxila_one/features/courses/presentation/course_list_screen.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_form_screen.dart';
import 'package:taxila_one/features/deadlines/presentation/deadlines_screen.dart';
import 'package:taxila_one/features/home/presentation/home_screen.dart';
import 'package:taxila_one/features/more/presentation/about_screen.dart';
import 'package:taxila_one/features/more/presentation/more_screen.dart';
import 'package:taxila_one/features/onboarding/presentation/welcome_screen.dart';
import 'package:taxila_one/features/planner/presentation/course_plan_screen.dart';
import 'package:taxila_one/features/policy/presentation/policy_editor_screen.dart';
import 'package:taxila_one/features/profile/presentation/profile_form_screen.dart';
import 'package:taxila_one/features/results/presentation/grades_screen.dart';
import 'package:taxila_one/features/results/presentation/result_form_screen.dart';
import 'package:taxila_one/features/settings/presentation/settings_screen.dart';
import 'package:taxila_one/features/timetable/presentation/slot_form_screen.dart';
import 'package:taxila_one/features/timetable/presentation/timetable_screen.dart';

export 'package:taxila_one/app/routes.dart';

part 'router.g.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// A full-screen page above the tab bar (forms and details).
GoRoute _page(
  String path,
  Widget Function(GoRouterState state) build, {
  List<RouteBase> routes = const [],
}) => GoRoute(
  path: path,
  parentNavigatorKey: _rootKey,
  builder: (context, state) => build(state),
  routes: routes,
);

int _idParam(GoRouterState state) =>
    int.tryParse(state.pathParameters['id'] ?? '') ?? -1;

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
    navigatorKey: _rootKey,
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
        routes: [
          GoRoute(
            path: 'profile',
            builder: (context, state) =>
                const ProfileFormScreen(mode: ProfileFormMode.setup),
          ),
        ],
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
                builder: (context, state) => const TimetableScreen(),
                routes: [
                  _page(
                    'new',
                    (state) => SlotFormScreen(
                      initialWeekday: int.tryParse(
                        state.uri.queryParameters['weekday'] ?? '',
                      ),
                    ),
                  ),
                  _page(
                    'slot/:id',
                    (state) => SlotFormScreen(slotId: _idParam(state)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.attendance,
                builder: (context, state) => const AttendanceScreen(),
                routes: [
                  _page(
                    'course/:id',
                    (state) =>
                        CourseAttendanceScreen(courseId: _idParam(state)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.grades,
                builder: (context, state) => const GradesScreen(),
                routes: [
                  _page(
                    'course/:id',
                    (state) => CoursePlanScreen(courseId: _idParam(state)),
                  ),
                  // Before 'results/:id', so "new" is not read as an id.
                  _page(
                    'results/new',
                    (state) => ResultFormScreen(
                      initialSemester: int.tryParse(
                        state.uri.queryParameters['semester'] ?? '',
                      ),
                    ),
                  ),
                  _page(
                    'results/:id',
                    (state) => ResultFormScreen(resultId: _idParam(state)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.more,
                builder: (context, state) => const MoreScreen(),
                routes: [
                  _page('courses', (_) => const CourseListScreen()),
                  _page('courses/new', (_) => const CourseFormScreen()),
                  _page(
                    'courses/:id',
                    (state) => CourseFormScreen(courseId: _idParam(state)),
                  ),
                  _page(
                    'profile',
                    (_) => const ProfileFormScreen(mode: ProfileFormMode.edit),
                  ),
                  _page(
                    'own-data',
                    (_) => const ProfileFormScreen(mode: ProfileFormMode.setup),
                  ),
                  _page('about', (_) => const AboutScreen()),
                  _page(
                    'deadlines',
                    (_) => const DeadlinesScreen(),
                    routes: [
                      // Before ':id', so "new" is not read as an id.
                      _page('new', (_) => const DeadlineFormScreen()),
                      _page(
                        ':id',
                        (state) =>
                            DeadlineFormScreen(deadlineId: _idParam(state)),
                      ),
                    ],
                  ),
                  _page(
                    'settings',
                    (_) => const SettingsScreen(),
                    routes: [
                      _page('policy', (_) => const PolicyEditorScreen()),
                    ],
                  ),
                ],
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
