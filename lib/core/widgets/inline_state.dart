import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Compact loading / error / empty states for a card or section, so one
/// failing section does not take the whole screen down.
class InlineState extends StatelessWidget {
  const InlineState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final actionLabel = this.actionLabel;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(icon, color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(width: Spacing.md),
          // The action sits under the message so a long label at large text
          // sizes cannot squeeze the message off-screen.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: context.text.bodyMedium),
                if (actionLabel != null && onAction != null)
                  TextButton(onPressed: onAction, child: Text(actionLabel)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Like `AsyncValueView`, for sections: inline states instead of full-screen.
class AsyncSection<T> extends StatelessWidget {
  const AsyncSection({
    required this.value,
    required this.data,
    this.onRetry,
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final value = this.value;
    if (value.hasValue) return data(value.requireValue);
    if (value.hasError) {
      return InlineState(
        icon: Icons.error_outline,
        message: value.error is StorageFailure
            ? l10n.stateErrorStorage
            : l10n.stateErrorGeneric,
        actionLabel: onRetry == null ? null : l10n.stateRetry,
        onAction: onRetry,
      );
    }
    return Semantics(
      label: l10n.stateLoading,
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: Spacing.lg),
        child: LinearProgressIndicator(),
      ),
    );
  }
}
