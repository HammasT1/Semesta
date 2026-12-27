import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/deadlines/domain/deadline_repository.dart';

part 'drift_deadline_repository.g.dart';

@riverpod
DeadlineRepository deadlineRepository(Ref ref) =>
    DriftDeadlineRepository(ref.watch(activeDatabaseProvider));

class DriftDeadlineRepository implements DeadlineRepository {
  DriftDeadlineRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Deadline>> watchOpen() =>
      (_db.select(_db.deadlines)
            ..where((d) => d.completedAt.isNull())
            ..orderBy([(d) => OrderingTerm.asc(d.dueAt)]))
          .watch()
          .map((rows) => rows.map(toEntity).toList());

  static Deadline toEntity(DeadlineRow row) => Deadline(
    id: row.id,
    kind: row.kind,
    title: row.title,
    dueAt: row.dueAt,
    priority: row.priority,
    courseId: row.courseId,
    reminderMinutesBefore: row.reminderMinutesBefore,
    completedAt: row.completedAt,
    notes: row.notes,
  );
}
