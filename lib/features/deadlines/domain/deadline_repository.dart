import 'package:taxila_one/features/deadlines/domain/deadline.dart';

abstract interface class DeadlineRepository {
  /// Deadlines not yet completed, soonest first.
  Stream<List<Deadline>> watchOpen();

  /// Every deadline, open or done, soonest first.
  Stream<List<Deadline>> watchAll();

  /// Inserts when `id` is 0, otherwise updates. Returns the id. Throws
  /// `ValidationFailure` for an empty or too long title, or a negative
  /// reminder.
  Future<int> save(Deadline deadline);

  /// Marks done at [at], or open again when [at] is `null`.
  Future<void> setCompleted(int id, DateTime? at);

  Future<void> delete(int id);
}
