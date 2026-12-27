import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';

part 'assessment.freezed.dart';
part 'assessment.g.dart';

/// One marked item in a course, such as "Quiz 2" or "Mid term".
@freezed
abstract class Assessment with _$Assessment {
  const factory Assessment({
    required int id,
    required int courseId,
    required AssessmentComponent component,
    required String title,
    required double total,

    /// Marks obtained, or `null` if not marked yet.
    double? obtained,
  }) = _Assessment;

  factory Assessment.fromJson(Map<String, dynamic> json) =>
      _$AssessmentFromJson(json);
}
