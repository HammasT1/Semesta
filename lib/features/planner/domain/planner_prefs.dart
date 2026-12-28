import 'package:freezed_annotation/freezed_annotation.dart';

part 'planner_prefs.freezed.dart';
part 'planner_prefs.g.dart';

/// The student's planner choices, kept per data mode.
@freezed
abstract class PlannerPrefs with _$PlannerPrefs {
  const factory PlannerPrefs({
    /// Grade letter the student expects, by course id. Courses without an
    /// entry use the grade their marks point to.
    @Default(<int, String>{}) Map<int, String> expectedGrades,
    double? targetCgpa,
  }) = _PlannerPrefs;

  factory PlannerPrefs.fromJson(Map<String, dynamic> json) =>
      _$PlannerPrefsFromJson(json);
}

abstract interface class PlannerPrefsRepository {
  Stream<PlannerPrefs> watch();

  /// `null` clears the choice, falling back to the marks.
  Future<void> setExpectedGrade(int courseId, String? grade);

  /// `null` clears the target.
  Future<void> setTargetCgpa(double? target);
}
