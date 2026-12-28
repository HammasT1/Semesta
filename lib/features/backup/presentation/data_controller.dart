import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/database/storage_guard.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/features/backup/data/backup_repository.dart';
import 'package:taxila_one/features/backup/domain/backup.dart';
import 'package:taxila_one/features/backup/presentation/backup_files.dart';

part 'data_controller.g.dart';

/// Backup, restore and "delete all data". State is the running action,
/// so screens can disable buttons while one is in progress.
@riverpod
class DataController extends _$DataController {
  @override
  FutureOr<void> build() {}

  BackupRepository get _repository =>
      BackupRepository(ref.read(activeDatabaseProvider));

  /// Exports the active mode and hands the file to the share sheet.
  Future<void> backup({required String subject}) => _run(() async {
    final now = ref.read(clockProvider)();
    final data = await _repository.export(now: now);
    final stamp = DateFormat('yyyy-MM-dd').format(now);
    await ref
        .read(backupFilesProvider)
        .share(
          fileName: '${AppConfig.backupFilePrefix}-$stamp.json',
          contents: BackupCodec.encode(data),
          subject: subject,
        );
  });

  /// Picks and reads a backup without changing anything, so the screen
  /// can ask for confirmation. `null` if the student cancelled.
  Future<BackupData?> pickBackup() async {
    BackupData? data;
    await _run(() async {
      final text = await ref.read(backupFilesProvider).pick();
      if (text != null) data = BackupCodec.decode(text);
    });
    return data;
  }

  /// Replaces the active mode's data with [data].
  Future<void> restore(BackupData data) =>
      _run(() => _repository.restore(data));

  /// Erases both modes and returns to the welcome screen.
  Future<void> deleteAll() => _run(() async {
    for (final mode in DataMode.values) {
      final db = ref.read(databaseProvider(mode));
      await guardStorage('delete all data', db.wipe);
    }
    await ref.read(appSettingsControllerProvider.notifier).setDataMode(null);
  });

  Future<void> _run(Future<void> Function() body) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(body);
    if (state case AsyncError(:final error, :final stackTrace)) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}
