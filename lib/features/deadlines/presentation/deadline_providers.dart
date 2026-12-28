import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/time/ticker.dart';
import 'package:taxila_one/features/deadlines/data/drift_deadline_repository.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/deadlines/domain/deadline_agenda.dart';

part 'deadline_providers.g.dart';

@riverpod
Stream<List<Deadline>> openDeadlines(Ref ref) =>
    ref.watch(deadlineRepositoryProvider).watchOpen();

@riverpod
Stream<List<Deadline>> allDeadlines(Ref ref) =>
    ref.watch(deadlineRepositoryProvider).watchAll();

/// Deadlines grouped for the Deadlines screen, regrouped every minute so
/// "today" and "overdue" stay true.
@riverpod
Future<DeadlineAgenda> deadlineAgenda(Ref ref) async {
  final now = await ref.watch(minuteTickerProvider.future);
  final all = await ref.watch(allDeadlinesProvider.future);
  return DeadlineAgendaBuilder.build(all, now);
}
