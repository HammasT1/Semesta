import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/timetable/domain/timetable_repository.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

part 'drift_timetable_repository.g.dart';

@riverpod
TimetableRepository timetableRepository(Ref ref) =>
    DriftTimetableRepository(ref.watch(activeDatabaseProvider));

class DriftTimetableRepository implements TimetableRepository {
  DriftTimetableRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<TimetableSlot>> watchAll() =>
      (_db.select(_db.timetableSlots)..orderBy([
            (s) => OrderingTerm.asc(s.weekday),
            (s) => OrderingTerm.asc(s.startMinute),
          ]))
          .watch()
          .map((rows) => rows.map(toEntity).toList());

  @override
  Future<int> save(TimetableSlot slot) async {
    if (slot.endMinute <= slot.startMinute) {
      throw const ValidationFailure('slot must end after it starts');
    }
    final companion = TimetableSlotsCompanion(
      courseId: Value(slot.courseId),
      weekday: Value(slot.weekday),
      startMinute: Value(slot.startMinute),
      endMinute: Value(slot.endMinute),
      room: Value(slot.room.trim()),
      kind: Value(slot.kind),
    );
    return await guardStorage('save timetable slot', () async {
      if (slot.id == 0) {
        return await _db.into(_db.timetableSlots).insert(companion);
      }
      final changed = await (_db.update(
        _db.timetableSlots,
      )..where((s) => s.id.equals(slot.id))).write(companion);
      if (changed == 0) throw NotFoundFailure('slot ${slot.id}');
      return slot.id;
    });
  }

  @override
  Future<void> delete(int id) => guardStorage(
    'delete timetable slot',
    () => (_db.delete(_db.timetableSlots)..where((s) => s.id.equals(id))).go(),
  );

  static TimetableSlot toEntity(TimetableSlotRow row) => TimetableSlot(
    id: row.id,
    courseId: row.courseId,
    weekday: row.weekday,
    startMinute: row.startMinute,
    endMinute: row.endMinute,
    room: row.room,
    kind: row.kind,
  );
}
