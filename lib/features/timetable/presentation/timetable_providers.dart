import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/time/ticker.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/presentation/course_providers.dart';
import 'package:taxila_one/features/timetable/data/drift_timetable_repository.dart';
import 'package:taxila_one/features/timetable/domain/schedule.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

part 'timetable_providers.g.dart';

@riverpod
Stream<List<TimetableSlot>> timetableSlots(Ref ref) =>
    ref.watch(timetableRepositoryProvider).watchAll();

/// Everything the timetable screens need in one value.
typedef TimetableData = ({
  List<TimetableSlot> slots,
  Map<int, Course> courses,
  Map<int, List<int>> clashes,
});

@riverpod
Future<TimetableData> timetableData(Ref ref) async {
  final slots = await ref.watch(timetableSlotsProvider.future);
  final courses = await ref.watch(coursesByIdProvider.future);
  return (slots: slots, courses: courses, clashes: Schedule.clashes(slots));
}

typedef NextClass = ({
  ClassOccurrence occurrence,
  Course course,
  DateTime now,

  /// Classes after this one that are still to come today.
  int laterToday,
});

/// The class in progress or next up, refreshed every minute. `null` when
/// the timetable is empty.
@riverpod
Future<NextClass?> nextClass(Ref ref) async {
  final now = await ref.watch(minuteTickerProvider.future);
  final data = await ref.watch(timetableDataProvider.future);
  final next = Schedule.next(data.slots, now);
  if (next == null) return null;
  final course = data.courses[next.slot.courseId];
  if (course == null) return null;
  final remaining = Schedule.remainingToday(data.slots, now);
  final index = remaining.indexOf(next);
  return (
    occurrence: next,
    course: course,
    now: now,
    laterToday: index < 0 ? 0 : remaining.length - index - 1,
  );
}
