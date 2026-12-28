import 'package:taxila_one/features/planner/domain/assessment.dart';

abstract interface class AssessmentRepository {
  /// Every course's marks, by course then component then id.
  Stream<List<Assessment>> watchAll();

  /// Inserts when `id` is 0, otherwise updates. Returns the id.
  /// Throws `ValidationFailure` for an empty title, a total that is not
  /// positive, or obtained marks outside 0..total.
  Future<int> save(Assessment assessment);

  Future<void> delete(int id);
}
