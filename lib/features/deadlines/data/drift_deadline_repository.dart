import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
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

  static const maxTitleLength = 120;
  static const maxNotesLength = 500;

  @override
  Stream<List<Deadline>> watchAll() =>
      (_db.select(_db.deadlines)..orderBy([(d) => OrderingTerm.asc(d.dueAt)]))
          .watch()
          .map((rows) => rows.map(toEntity).toList());

  @override
  Future<int> save(Deadline deadline) {
    final title = deadline.title.trim();
    final notes = deadline.notes?.trim();
    final reminder = deadline.reminderMinutesBefore;
    if (title.isEmpty || title.length > maxTitleLength) {
      throw const ValidationFailure('deadline title');
    }
    if (notes != null && notes.length > maxNotesLength) {
      throw const ValidationFailure('deadline notes');
    }
    if (reminder != null && reminder < 0) {
      throw const ValidationFailure('deadline reminder');
    }
    final companion = DeadlinesCompanion(
      kind: Value(deadline.kind),
      title: Value(title),
      dueAt: Value(deadline.dueAt),
      priority: Value(deadline.priority),
      courseId: Value(deadline.courseId),
      reminderMinutesBefore: Value(reminder),
      completedAt: Value(deadline.completedAt),
      notes: Value(notes == null || notes.isEmpty ? null : notes),
    );
    return guardStorage('save deadline', () async {
      if (deadline.id == 0) {
        return await _db.into(_db.deadlines).insert(companion);
      }
      final changed = await (_db.update(
        _db.deadlines,
      )..where((d) => d.id.equals(deadline.id))).write(companion);
      if (changed == 0) throw NotFoundFailure('deadline ${deadline.id}');
      return deadline.id;
    });
  }

  @override
  Future<void> setCompleted(int id, DateTime? at) =>
      guardStorage('complete deadline', () async {
        final changed =
            await (_db.update(_db.deadlines)..where((d) => d.id.equals(id)))
                .write(DeadlinesCompanion(completedAt: Value(at)));
        if (changed == 0) throw NotFoundFailure('deadline $id');
      });

  @override
  Future<void> delete(int id) => guardStorage(
    'delete deadline',
    () => (_db.delete(_db.deadlines)..where((d) => d.id.equals(id))).go(),
  );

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
