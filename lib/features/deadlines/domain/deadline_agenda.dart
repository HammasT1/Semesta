import 'package:taxila_one/features/deadlines/domain/deadline.dart';

/// Where an open deadline falls relative to now.
enum DeadlineBucket {
  /// Due time has passed.
  overdue,

  /// Due later today.
  today,

  /// Due in the next seven days, after today.
  thisWeek,

  /// Due after that.
  later,
}

typedef DeadlineAgenda = ({
  /// Open deadlines per bucket, soonest first. Empty buckets are absent.
  Map<DeadlineBucket, List<Deadline>> open,

  /// Completed deadlines, most recently completed first.
  List<Deadline> done,
});

abstract final class DeadlineAgendaBuilder {
  static const int weekDays = 7;

  static DeadlineAgenda build(Iterable<Deadline> deadlines, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final weekEnd = DateTime(today.year, today.month, today.day + weekDays + 1);

    final open = <DeadlineBucket, List<Deadline>>{};
    final done = <Deadline>[];
    for (final d in deadlines) {
      if (d.isDone) {
        done.add(d);
        continue;
      }
      final bucket = d.dueAt.isBefore(now)
          ? DeadlineBucket.overdue
          : d.dueAt.isBefore(tomorrow)
          ? DeadlineBucket.today
          : d.dueAt.isBefore(weekEnd)
          ? DeadlineBucket.thisWeek
          : DeadlineBucket.later;
      open.putIfAbsent(bucket, () => []).add(d);
    }
    for (final list in open.values) {
      list.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    }
    done.sort((a, b) => b.completedAt!.compareTo(a.completedAt!));
    return (
      open: {for (final bucket in DeadlineBucket.values) bucket: ?open[bucket]},
      done: done,
    );
  }
}
