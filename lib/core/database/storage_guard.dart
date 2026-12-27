import 'package:taxila_one/core/errors/app_failure.dart';

/// Runs a database operation and converts any exception it throws into a
/// [StorageFailure] that keeps the original as `cause` and the original
/// stack trace. [AppFailure]s pass through unchanged; [Error]s (bugs) are
/// never caught.
Future<T> guardStorage<T>(String action, Future<T> Function() body) async {
  try {
    return await body();
  } on AppFailure {
    rethrow;
  } on Exception catch (e, stack) {
    Error.throwWithStackTrace(StorageFailure(action, cause: e), stack);
  }
}
