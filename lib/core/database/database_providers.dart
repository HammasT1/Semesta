import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';

part 'database_providers.g.dart';

/// One database per data mode, opened lazily and closed on dispose.
@Riverpod(keepAlive: true)
AppDatabase database(Ref ref, DataMode mode) {
  final db = AppDatabase.named(mode.fileName);
  ref.onDispose(db.close);
  return db;
}

/// The database for the current mode. Before onboarding this is the
/// personal database, so the onboarding form can write the profile into
/// it.
@Riverpod(keepAlive: true)
AppDatabase activeDatabase(Ref ref) {
  final mode = ref.watch(dataModeProvider) ?? DataMode.personal;
  return ref.watch(databaseProvider(mode));
}
