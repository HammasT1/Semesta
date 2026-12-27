import 'package:taxila_one/features/deadlines/domain/deadline.dart';

abstract interface class DeadlineRepository {
  /// Deadlines not yet completed, soonest first.
  Stream<List<Deadline>> watchOpen();
}
