import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/features/profile/domain/profile.dart';
import 'package:taxila_one/features/profile/domain/profile_repository.dart';

part 'drift_profile_repository.g.dart';

@riverpod
ProfileRepository profileRepository(Ref ref) =>
    DriftProfileRepository(ref.watch(activeDatabaseProvider));

class DriftProfileRepository implements ProfileRepository {
  DriftProfileRepository(this._db);

  static const _rowId = 1;
  final AppDatabase _db;

  @override
  Stream<Profile?> watch() =>
      (_db.select(_db.profiles)..where((p) => p.id.equals(_rowId)))
          .watchSingleOrNull()
          .map((row) => row == null ? null : _toEntity(row));

  @override
  Future<Profile?> load() => guardStorage('load profile', () async {
    final row = await (_db.select(
      _db.profiles,
    )..where((p) => p.id.equals(_rowId))).getSingleOrNull();
    return row == null ? null : _toEntity(row);
  });

  @override
  Future<void> save(Profile profile) => guardStorage(
    'save profile',
    () => _db
        .into(_db.profiles)
        .insertOnConflictUpdate(
          ProfilesCompanion.insert(
            id: const Value(_rowId),
            name: profile.name.trim(),
            department: profile.department.trim(),
            session: profile.session.trim(),
            semester: profile.semester,
          ),
        ),
  );

  static Profile _toEntity(ProfileRow row) => Profile(
    name: row.name,
    department: row.department,
    session: row.session,
    semester: row.semester,
  );
}
