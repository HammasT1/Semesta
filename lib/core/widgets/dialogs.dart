import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Asks a yes/no question. Returns `true` only if the student confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final colors = Theme.of(context).colorScheme;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.actionCancel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                )
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Logs [error] with its stack trace and shows a short, student-facing
/// message. Every caught failure in the UI goes through here.
void showFailureSnackBar(
  BuildContext context,
  Object error, [
  StackTrace? stack,
]) {
  developer.log(
    'Action failed',
    name: 'taxila_one',
    error: error,
    stackTrace: stack,
  );
  final l10n = context.l10n;
  final message = switch (error) {
    StorageFailure() => l10n.stateErrorStorage,
    ValidationFailure() => l10n.failureValidation,
    NotFoundFailure() => l10n.failureNotFound,
    BackupFailure(tooNew: true) => l10n.restoreTooNew,
    BackupFailure() => l10n.restoreInvalid(AppConfig.appName),
    _ => l10n.stateErrorGeneric,
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void showMessageSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
