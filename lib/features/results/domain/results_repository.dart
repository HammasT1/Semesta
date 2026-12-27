import 'package:taxila_one/features/results/domain/semester_result.dart';

abstract interface class ResultsRepository {
  /// All results, by semester then course code.
  Stream<List<SemesterResult>> watchAll();
}
