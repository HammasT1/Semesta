import 'package:taxila_one/features/courses/domain/course.dart';

abstract interface class CourseRepository {
  /// All courses, ordered by code.
  Stream<List<Course>> watchAll();

  /// Returns the new course's id.
  Future<int> add(CourseDraft draft);
  Future<void> update(Course course);

  /// Also removes the course's slots, attendance and assessments.
  Future<void> delete(int id);
}
