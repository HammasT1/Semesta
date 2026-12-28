import 'package:taxila_one/features/results/domain/semester_result.dart';

abstract interface class ResultsRepository {
  /// All results, by semester then course code.
  Stream<List<SemesterResult>> watchAll();

  /// Inserts when `id` is 0, otherwise updates. Returns the id.
  /// Throws `ValidationFailure` for out-of-range or empty fields.
  Future<int> save(SemesterResult result);

  Future<void> delete(int id);
}
