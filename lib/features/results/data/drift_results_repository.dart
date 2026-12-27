import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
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

  static SemesterResult toEntity(SemesterResultRow row) => SemesterResult(
    id: row.id,
    semester: row.semester,
    courseCode: row.courseCode,
    courseTitle: row.courseTitle,
    creditHours: row.creditHours,
    grade: row.grade,
  );
}
