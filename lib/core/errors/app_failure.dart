/// Typed failures that cross layer boundaries. Repositories translate
/// storage exceptions into these; presentation turns them into messages.
sealed class AppFailure implements Exception {
  const AppFailure(this.message, {this.cause});

  /// Developer-facing description. Not shown to students.
  final String message;
  final Object? cause;

  @override
  String toString() => '$kind: $message${cause == null ? '' : ' ($cause)'}';

  /// Stable name for logs (runtimeType can be minified).
  String get kind;
}

/// The local database could not be read or written.
final class StorageFailure extends AppFailure {
  const StorageFailure(super.message, {super.cause});

  @override
  String get kind => 'storage';
}

/// Input broke a rule (e.g. a slot ending before it starts).
final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {super.cause});

  @override
  String get kind => 'validation';
}

/// The requested record no longer exists.
final class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.message, {super.cause});

  @override
  String get kind => 'notFound';
}

/// A backup file could not be written, read or understood.
final class BackupFailure extends AppFailure {
  const BackupFailure(super.message, {super.cause, this.tooNew = false});

  /// The file is a backup, but from a newer app version.
  final bool tooNew;

  @override
  String get kind => 'backup';
}

/// The OS refused a permission the action needs.
final class PermissionFailure extends AppFailure {
  const PermissionFailure(super.message, {super.cause});

  @override
  String get kind => 'permission';
}
