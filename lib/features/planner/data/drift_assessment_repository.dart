import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/planner/domain/assessment.dart';
import 'package:taxila_one/features/planner/domain/assessment_repository.dart';

part 'drift_assessment_repository.g.dart';

@riverpod
AssessmentRepository assessmentRepository(Ref ref) =>
    DriftAssessmentRepository(ref.watch(activeDatabaseProvider));

class DriftAssessmentRepository implements AssessmentRepository {
  DriftAssessmentRepository(this._db);

  static const maxTitleLength = 80;

  final AppDatabase _db;

  @override
  Stream<List<Assessment>> watchAll() =>
      (_db.select(_db.assessments)..orderBy([
            (a) => OrderingTerm.asc(a.courseId),
            (a) => OrderingTerm.asc(a.component),
            (a) => OrderingTerm.asc(a.id),
          ]))
          .watch()
          .map((rows) => rows.map(toEntity).toList());

  @override
  Future<int> save(Assessment assessment) {
    final title = assessment.title.trim();
    final obtained = assessment.obtained;
    if (title.isEmpty || title.length > maxTitleLength) {
      throw const ValidationFailure('assessment title');
    }
    if (!(assessment.total > 0)) {
      throw const ValidationFailure('assessment total');
    }
    if (obtained != null && (obtained < 0 || obtained > assessment.total)) {
      throw const ValidationFailure('assessment obtained');
    }
    final companion = AssessmentsCompanion(
      courseId: Value(assessment.courseId),
      component: Value(assessment.component),
      title: Value(title),
      total: Value(assessment.total),
      obtained: Value(obtained),
    );
    return guardStorage('save assessment', () async {
      if (assessment.id == 0) {
        return await _db.into(_db.assessments).insert(companion);
      }
      final changed = await (_db.update(
        _db.assessments,
      )..where((a) => a.id.equals(assessment.id))).write(companion);
      if (changed == 0) throw NotFoundFailure('assessment ${assessment.id}');
      return assessment.id;
    });
  }

  @override
  Future<void> delete(int id) => guardStorage(
    'delete assessment',
    () => (_db.delete(_db.assessments)..where((a) => a.id.equals(id))).go(),
  );

  static Assessment toEntity(AssessmentRow row) => Assessment(
    id: row.id,
    courseId: row.courseId,
    component: row.component,
    title: row.title,
    total: row.total,
    obtained: row.obtained,
  );
}
