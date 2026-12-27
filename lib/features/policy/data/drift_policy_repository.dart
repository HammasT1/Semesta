import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/policy/domain/policy_repository.dart';

part 'drift_policy_repository.g.dart';

@riverpod
PolicyRepository policyRepository(Ref ref) =>
    DriftPolicyRepository(ref.watch(activeDatabaseProvider));

/// The policy in effect. Defaults to the prospectus values.
@riverpod
Stream<AcademicPolicy> academicPolicy(Ref ref) =>
    ref.watch(policyRepositoryProvider).watch();

class DriftPolicyRepository implements PolicyRepository {
  DriftPolicyRepository(this._db);

  static const key = 'academic_policy';
  final AppDatabase _db;

  @override
  Stream<AcademicPolicy> watch() =>
      (_db.select(
        _db.keyValues,
      )..where((kv) => kv.key.equals(key))).watchSingleOrNull().map(
        (row) => row == null ? AcademicPolicy.ugProspectus : _decode(row.value),
      );

  @override
  Future<void> save(AcademicPolicy policy) {
    final issues = policy.validate();
    if (issues.isNotEmpty) {
      throw ValidationFailure(
        'policy: ${issues.map((i) => i.name).join(', ')}',
      );
    }
    return guardStorage(
      'save policy',
      () => _db
          .into(_db.keyValues)
          .insertOnConflictUpdate(
            KeyValuesCompanion.insert(
              key: key,
              value: jsonEncode(policy.toJson()),
            ),
          ),
    );
  }

  @override
  Future<void> resetToDefault() => guardStorage(
    'reset policy',
    () => (_db.delete(_db.keyValues)..where((kv) => kv.key.equals(key))).go(),
  );

  /// A stored policy that cannot be read is a real failure: surface it
  /// rather than silently falling back to defaults.
  static AcademicPolicy _decode(String json) {
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return AcademicPolicy.fromJson(map);
    } on Object catch (e) {
      throw StorageFailure('stored academic policy is unreadable', cause: e);
    }
  }
}
