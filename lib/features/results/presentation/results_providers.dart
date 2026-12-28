import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/results/data/drift_results_repository.dart';
import 'package:taxila_one/features/results/domain/gpa_calculator.dart';
import 'package:taxila_one/features/results/domain/semester_result.dart';

part 'results_providers.g.dart';

@riverpod
Stream<List<SemesterResult>> semesterResults(Ref ref) =>
    ref.watch(resultsRepositoryProvider).watchAll();

@riverpod
Future<GpaSummary> gpaSummary(Ref ref) async {
  final results = await ref.watch(semesterResultsProvider.future);
  final policy = await ref.watch(academicPolicyProvider.future);
  return GpaCalculator.summarize(results, policy);
}

typedef ResultsOverview = ({
  GpaSummary summary,

  /// Results by semester, in semester order.
  Map<int, List<SemesterResult>> bySemester,

  /// Ids of results that count toward CGPA (latest attempts with a
  /// recognized grade).
  Set<int> countedIds,
  AcademicPolicy policy,
});

@riverpod
Future<ResultsOverview> resultsOverview(Ref ref) async {
  final results = await ref.watch(semesterResultsProvider.future);
  final policy = await ref.watch(academicPolicyProvider.future);
  final bySemester = <int, List<SemesterResult>>{};
  for (final r in results) {
    bySemester.putIfAbsent(r.semester, () => []).add(r);
  }
  return (
    summary: GpaCalculator.summarize(results, policy),
    bySemester: Map.fromEntries(
      bySemester.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    ),
    countedIds: {
      for (final r in GpaCalculator.latestAttempts(
        results.where((r) => policy.pointsFor(r.grade) != null),
      ))
        r.id,
    },
    policy: policy,
  );
}
