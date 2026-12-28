import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/results/domain/semester_result.dart';

part 'gpa_calculator.freezed.dart';

@freezed
abstract class SemesterGpa with _$SemesterGpa {
  const factory SemesterGpa({
    required int semester,
    required double sgpa,
    required int credits,

    /// CGPA at the end of this semester, counting repeats up to then.
    required double cgpa,
  }) = _SemesterGpa;
}

@freezed
abstract class GpaSummary with _$GpaSummary {
  const factory GpaSummary({
    /// `null` when no graded credits exist yet.
    required double? cgpa,

    /// Credits counted in [cgpa] (latest attempts only).
    required int credits,
    required List<SemesterGpa> semesters,

    /// Results whose letter is not in the policy's grade scale. They are
    /// left out of every average and should be shown to the student.
    required List<SemesterResult> unrecognized,
  }) = _GpaSummary;
}

/// GPA = sum(grade points x credit hours) / sum(credit hours).
///
/// SGPA uses every course taken that semester. CGPA counts only the latest
/// attempt of each course code, so a repeated course replaces its earlier
/// grade.
abstract final class GpaCalculator {
  static double? average(Iterable<({double points, int credits})> items) {
    var weighted = 0.0;
    var credits = 0;
    for (final item in items) {
      weighted += item.points * item.credits;
      credits += item.credits;
    }
    return credits == 0 ? null : weighted / credits;
  }

  static GpaSummary summarize(
    List<SemesterResult> results,
    AcademicPolicy policy,
  ) {
    final recognized = <SemesterResult>[];
    final unrecognized = <SemesterResult>[];
    for (final r in results) {
      (policy.pointsFor(r.grade) == null ? unrecognized : recognized).add(r);
    }

    ({double points, int credits}) weight(SemesterResult r) =>
        (points: policy.pointsFor(r.grade)!, credits: r.creditHours);

    final semesterNumbers = {for (final r in recognized) r.semester}.toList()
      ..sort();
    final semesters = <SemesterGpa>[
      for (final number in semesterNumbers)
        () {
          final taken = recognized.where((r) => r.semester == number);
          final upTo = latestAttempts(
            recognized.where((r) => r.semester <= number),
          );
          return SemesterGpa(
            semester: number,
            sgpa: average(taken.map(weight))!,
            credits: taken.fold(0, (sum, r) => sum + r.creditHours),
            cgpa: average(upTo.map(weight))!,
          );
        }(),
    ];

    final counted = latestAttempts(recognized);
    return GpaSummary(
      cgpa: average(counted.map(weight)),
      credits: counted.fold(0, (sum, r) => sum + r.creditHours),
      semesters: semesters,
      unrecognized: unrecognized,
    );
  }

  /// A course code for matching: no spaces or punctuation, upper case.
  static String normalizeCode(String code) =>
      code.replaceAll(RegExp('[^A-Za-z0-9]'), '').toUpperCase();

  /// The latest attempt per course code. Codes match ignoring case,
  /// spaces and punctuation, so "MA-102" and "ma 102" are one course. Ties
  /// within one semester keep the later-entered result.
  static List<SemesterResult> latestAttempts(Iterable<SemesterResult> results) {
    final latest = <String, SemesterResult>{};
    for (final r in results) {
      final key = normalizeCode(r.courseCode);
      final current = latest[key];
      if (current == null ||
          r.semester > current.semester ||
          (r.semester == current.semester && r.id > current.id)) {
        latest[key] = r;
      }
    }
    return latest.values.toList();
  }
}
