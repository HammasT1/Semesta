import 'package:freezed_annotation/freezed_annotation.dart';

part 'semester_result.freezed.dart';
part 'semester_result.g.dart';

/// A graded course from a finished semester. If the same course code
/// appears in several semesters, the latest attempt counts toward CGPA.
@freezed
abstract class SemesterResult with _$SemesterResult {
  const factory SemesterResult({
    required int id,
    required int semester,
    required String courseCode,
    required String courseTitle,
    required int creditHours,

    /// Letter grade as printed on the result, e.g. "B+".
    required String grade,
  }) = _SemesterResult;

  factory SemesterResult.fromJson(Map<String, dynamic> json) =>
      _$SemesterResultFromJson(json);
}
