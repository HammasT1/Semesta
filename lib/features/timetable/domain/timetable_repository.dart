import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

abstract interface class TimetableRepository {
  /// All slots ordered by weekday then start time.
  Stream<List<TimetableSlot>> watchAll();

  /// Inserts when `slot.id` is 0, otherwise updates. Returns the id.
  /// Throws `ValidationFailure` if the slot does not end after it starts.
  Future<int> save(TimetableSlot slot);
  Future<void> delete(int id);
}
