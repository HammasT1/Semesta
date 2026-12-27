import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/async_value_view.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/courses/presentation/course_ui.dart';
import 'package:taxila_one/l10n/l10n.dart';

class CourseListScreen extends ConsumerWidget {
  const CourseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final courses = ref.watch(coursesProvider);
    final hasCourses = courses.value?.isNotEmpty ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.coursesTitle)),
      floatingActionButton: hasCourses
          ? FloatingActionButton.extended(
              onPressed: () => context.push(Routes.courseNew),
              icon: const Icon(Icons.add),
              label: Text(l10n.courseAdd),
            )
          : null,
      body: AsyncValueView(
        value: courses,
        onRetry: () => ref.invalidate(coursesProvider),
        data: (courses) {
          if (courses.isEmpty) {
            return StateView(
              icon: Icons.menu_book_outlined,
              title: l10n.coursesEmptyTitle,
              message: l10n.coursesEmptyHint,
              actionLabel: l10n.courseAdd,
              onAction: () => context.push(Routes.courseNew),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: Spacing.xxxl * 2),
            itemCount: courses.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final course = courses[i];
              return ListTile(
                title: Text(course.displayName),
                subtitle: Text(
                  l10n.courseSummary(
                    course.credits(context),
                    course.kind.label(context),
                    course.semester,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(Routes.courseEdit(course.id)),
              );
            },
          );
        },
      ),
    );
  }
}
