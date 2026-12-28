import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/attendance/domain/attendance_repository.dart';

part 'drift_attendance_repository.g.dart';

@riverpod
AttendanceRepository attendanceRepository(Ref ref) =>
    DriftAttendanceRepository(ref.watch(activeDatabaseProvider));

class DriftAttendanceRepository implements AttendanceRepository {
  DriftAttendanceRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<Map<int, AttendanceTally>> watchTallies() {
    final present = AttendanceStatus.present.name;
    final cancelled = AttendanceStatus.cancelled.name;
    return _db
        .customSelect(
          'SELECT course_id, '
          "SUM(status = '$present') AS attended, "
          "SUM(status != '$cancelled') AS held, "
          "SUM(status = '$cancelled') AS cancelled "
          'FROM attendance_records GROUP BY course_id',
          readsFrom: {_db.attendanceRecords},
        )
        .watch()
        .map(
          (rows) => {
            for (final r in rows)
              r.read<int>('course_id'): AttendanceTally(
                attended: r.read<int>('attended'),
                held: r.read<int>('held'),
                cancelled: r.read<int>('cancelled'),
              ),
          },
        );
  }

  @override
  Stream<List<AttendanceRecord>> watchForCourse(int courseId) =>
      (_db.select(_db.attendanceRecords)
            ..where((r) => r.courseId.equals(courseId))
            ..orderBy([
              (r) => OrderingTerm.desc(r.date),
              (r) => OrderingTerm.desc(r.id),
            ]))
          .watch()
          .map((rows) => rows.map(toEntity).toList());

  @override
  Stream<List<AttendanceRecord>> watchOnDate(DateTime date) =>
      (_db.select(_db.attendanceRecords)
            ..where((r) => r.date.equals(_day(date)))
            ..orderBy([(r) => OrderingTerm.asc(r.id)]))
          .watch()
          .map((rows) => rows.map(toEntity).toList());

  @override
  Future<int> mark({
    required int courseId,
    required DateTime date,
    required AttendanceStatus status,
    int? slotId,
  }) => guardStorage(
    'mark attendance',
    () => _db.transaction(() async {
      final day = _day(date);
      if (slotId != null) {
        final existing =
            await (_db.select(_db.attendanceRecords)
                  ..where((r) => r.slotId.equals(slotId) & r.date.equals(day))
                  ..limit(1))
                .getSingleOrNull();
        if (existing != null) {
          await (_db.update(_db.attendanceRecords)
                ..where((r) => r.id.equals(existing.id)))
              .write(AttendanceRecordsCompanion(status: Value(status)));
          return existing.id;
        }
      }
      return await _db
          .into(_db.attendanceRecords)
          .insert(
            AttendanceRecordsCompanion.insert(
              courseId: courseId,
              date: day,
              status: status,
              slotId: Value(slotId),
            ),
          );
    }),
  );

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Future<void> changeStatus(int recordId, AttendanceStatus status) =>
      guardStorage('change attendance', () async {
        final changed =
            await (_db.update(_db.attendanceRecords)
                  ..where((r) => r.id.equals(recordId)))
                .write(AttendanceRecordsCompanion(status: Value(status)));
        if (changed == 0) throw NotFoundFailure('attendance $recordId');
      });

  @override
  Future<void> delete(int recordId) => guardStorage(
    'delete attendance',
    () => (_db.delete(
      _db.attendanceRecords,
    )..where((r) => r.id.equals(recordId))).go(),
  );

  static AttendanceRecord toEntity(AttendanceRecordRow row) => AttendanceRecord(
    id: row.id,
    courseId: row.courseId,
    date: row.date,
    status: row.status,
    slotId: row.slotId,
  );
}
