import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/features/deadlines/data/drift_deadline_repository.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';

part 'deadline_providers.g.dart';

@riverpod
Stream<List<Deadline>> openDeadlines(Ref ref) =>
    ref.watch(deadlineRepositoryProvider).watchOpen();
