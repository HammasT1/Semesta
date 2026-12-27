import 'package:freezed_annotation/freezed_annotation.dart';

part 'course.freezed.dart';
part 'course.g.dart';

/// How a course is assessed. Derived from its credit split.
enum CourseKind { theory, lab, theoryLab }

@freezed
abstract class Course with _$Course {
  const factory Course({
    required int id,
    required String code,
    required String title,
    required int theoryCredits,
    required int labCredits,
    required int semester,
    String? instructor,
  }) = _Course;

  const Course._();

  factory Course.fromJson(Map<String, dynamic> json) => _$CourseFromJson(json);

  int get creditHours => theoryCredits + labCredits;

  CourseKind get kind {
    if (labCredits == 0) return CourseKind.theory;
    if (theoryCredits == 0) return CourseKind.lab;
    return CourseKind.theoryLab;
  }
}

/// Input for creating or editing a course; `id` is assigned by storage.
@freezed
abstract class CourseDraft with _$CourseDraft {
  const factory CourseDraft({
    required String code,
    required String title,
    required int theoryCredits,
    required int labCredits,
    required int semester,
    String? instructor,
  }) = _CourseDraft;
}
