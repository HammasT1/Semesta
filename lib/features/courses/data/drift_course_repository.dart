import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/courses/domain/course_repository.dart';

part 'drift_course_repository.g.dart';

@riverpod
CourseRepository courseRepository(Ref ref) =>
    DriftCourseRepository(ref.watch(activeDatabaseProvider));

class DriftCourseRepository implements CourseRepository {
  DriftCourseRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Course>> watchAll() =>
      (_db.select(_db.courses)..orderBy([(c) => OrderingTerm.asc(c.code)]))
          .watch()
          .map((rows) => rows.map(toEntity).toList());

  @override
  Future<int> add(CourseDraft draft) => guardStorage(
    'add course',
    () => _db
        .into(_db.courses)
        .insert(
          CoursesCompanion.insert(
            code: draft.code.trim(),
            title: draft.title.trim(),
            theoryCredits: draft.theoryCredits,
            labCredits: draft.labCredits,
            semester: draft.semester,
            instructor: Value(_blankToNull(draft.instructor)),
          ),
        ),
  );

  @override
  Future<void> update(Course course) => guardStorage('update course', () async {
    final changed =
        await (_db.update(
          _db.courses,
        )..where((c) => c.id.equals(course.id))).write(
          CoursesCompanion(
            code: Value(course.code.trim()),
            title: Value(course.title.trim()),
            theoryCredits: Value(course.theoryCredits),
            labCredits: Value(course.labCredits),
            semester: Value(course.semester),
            instructor: Value(_blankToNull(course.instructor)),
          ),
        );
    if (changed == 0) throw NotFoundFailure('course ${course.id}');
  });

  @override
  Future<void> delete(int id) => guardStorage(
    'delete course',
    () => (_db.delete(_db.courses)..where((c) => c.id.equals(id))).go(),
  );

  static Course toEntity(CourseRow row) => Course(
    id: row.id,
    code: row.code,
    title: row.title,
    theoryCredits: row.theoryCredits,
    labCredits: row.labCredits,
    semester: row.semester,
    instructor: row.instructor,
  );

  static String? _blankToNull(String? s) {
    final trimmed = s?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
