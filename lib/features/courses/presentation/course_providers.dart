import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/features/courses/data/drift_course_repository.dart';
import 'package:taxila_one/features/courses/domain/course.dart';

part 'course_providers.g.dart';

@riverpod
Stream<List<Course>> courses(Ref ref) =>
    ref.watch(courseRepositoryProvider).watchAll();

/// Courses keyed by id, for screens that show slots or records.
@riverpod
Future<Map<int, Course>> coursesById(Ref ref) async {
  final courses = await ref.watch(coursesProvider.future);
  return {for (final c in courses) c.id: c};
}
