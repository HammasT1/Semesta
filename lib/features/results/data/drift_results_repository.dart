import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/results/domain/results_repository.dart';
import 'package:taxila_one/features/results/domain/semester_result.dart';

part 'drift_results_repository.g.dart';

@riverpod
ResultsRepository resultsRepository(Ref ref) =>
    DriftResultsRepository(ref.watch(activeDatabaseProvider));

class DriftResultsRepository implements ResultsRepository {
  DriftResultsRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<SemesterResult>> watchAll() =>
      (_db.select(_db.semesterResults)..orderBy([
            (r) => OrderingTerm.asc(r.semester),
            (r) => OrderingTerm.asc(r.courseCode),
          ]))
          .watch()
          .map((rows) => rows.map(toEntity).toList());

  static const maxSemester = 12;
  static const maxCredits = 12;
  static const maxCodeLength = 20;
  static const maxTitleLength = 120;
  static const maxGradeLength = 3;

  @override
  Future<int> save(SemesterResult result) {
    final code = result.courseCode.trim();
    final title = result.courseTitle.trim();
    final grade = result.grade.trim().toUpperCase();
    if (result.semester < 1 || result.semester > maxSemester) {
      throw const ValidationFailure('result semester');
    }
    if (result.creditHours < 1 || result.creditHours > maxCredits) {
      throw const ValidationFailure('result credits');
    }
    if (code.isEmpty || code.length > maxCodeLength) {
      throw const ValidationFailure('result code');
    }
    if (title.isEmpty || title.length > maxTitleLength) {
      throw const ValidationFailure('result title');
    }
    if (grade.isEmpty || grade.length > maxGradeLength) {
      throw const ValidationFailure('result grade');
    }
    final companion = SemesterResultsCompanion(
      semester: Value(result.semester),
      courseCode: Value(code),
      courseTitle: Value(title),
      creditHours: Value(result.creditHours),
      grade: Value(grade),
    );
    return guardStorage('save result', () async {
      if (result.id == 0) {
        return await _db.into(_db.semesterResults).insert(companion);
      }
      final changed = await (_db.update(
        _db.semesterResults,
      )..where((r) => r.id.equals(result.id))).write(companion);
      if (changed == 0) throw NotFoundFailure('result ${result.id}');
      return result.id;
    });
  }

  @override
  Future<void> delete(int id) => guardStorage(
    'delete result',
    () => (_db.delete(_db.semesterResults)..where((r) => r.id.equals(id))).go(),
  );

  static SemesterResult toEntity(SemesterResultRow row) => SemesterResult(
    id: row.id,
    semester: row.semester,
    courseCode: row.courseCode,
    courseTitle: row.courseTitle,
    creditHours: row.creditHours,
    grade: row.grade,
  );
}
