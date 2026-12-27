import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/features/policy/data/drift_policy_repository.dart';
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
