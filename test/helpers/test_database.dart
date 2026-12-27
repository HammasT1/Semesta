import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:taxila_one/core/database/app_database.dart';

/// A fresh in-memory database with the real schema and foreign keys on.
AppDatabase memoryDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}
