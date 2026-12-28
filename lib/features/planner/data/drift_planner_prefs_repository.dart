import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/planner/domain/planner_prefs.dart';

part 'drift_planner_prefs_repository.g.dart';

@riverpod
PlannerPrefsRepository plannerPrefsRepository(Ref ref) =>
    DriftPlannerPrefsRepository(ref.watch(activeDatabaseProvider));

/// Stored as one JSON value in the key-value table of the active mode.
class DriftPlannerPrefsRepository implements PlannerPrefsRepository {
  DriftPlannerPrefsRepository(this._db);

  static const key = 'planner_prefs';
  final AppDatabase _db;

  @override
  Stream<PlannerPrefs> watch() =>
      (_db.select(
        _db.keyValues,
      )..where((kv) => kv.key.equals(key))).watchSingleOrNull().map(
        (row) => row == null ? const PlannerPrefs() : _decode(row.value),
      );

  @override
  Future<void> setExpectedGrade(int courseId, String? grade) =>
      _update((prefs) {
        final grades = {...prefs.expectedGrades};
        if (grade == null) {
          grades.remove(courseId);
        } else {
          grades[courseId] = grade;
        }
        return prefs.copyWith(expectedGrades: grades);
      });

  @override
  Future<void> setTargetCgpa(double? target) =>
      _update((prefs) => prefs.copyWith(targetCgpa: target));

  Future<void> _update(PlannerPrefs Function(PlannerPrefs) change) =>
      guardStorage(
        'save planner',
        () => _db.transaction(() async {
          final row = await (_db.select(
            _db.keyValues,
          )..where((kv) => kv.key.equals(key))).getSingleOrNull();
          final current = row == null
              ? const PlannerPrefs()
              : _decode(row.value);
          await _db
              .into(_db.keyValues)
              .insertOnConflictUpdate(
                KeyValuesCompanion.insert(
                  key: key,
                  value: jsonEncode(change(current).toJson()),
                ),
              );
        }),
      );

  static PlannerPrefs _decode(String json) {
    try {
      return PlannerPrefs.fromJson(jsonDecode(json) as Map<String, dynamic>);
    } on Object catch (e) {
      throw StorageFailure('stored planner choices are unreadable', cause: e);
    }
  }
}
