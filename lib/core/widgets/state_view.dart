import 'package:flutter/material.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Full-area message used for every loading, empty, error and offline
/// state, so they look designed and consistent across screens.
class StateView extends StatelessWidget {
  const StateView({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  }) : _loading = false;

  const StateView._loading({required this.title})
    : icon = Icons.hourglass_empty,
      message = null,
      actionLabel = null,
      onAction = null,
      _loading = true;

  factory StateView.loading(BuildContext context) =>
      StateView._loading(title: context.l10n.stateLoading);

  factory StateView.error(
    BuildContext context, {
    required Object error,
    VoidCallback? onRetry,
  }) {
    final l10n = context.l10n;
    return StateView(
      icon: Icons.error_outline,
      title: l10n.stateErrorTitle,
      message: error is StorageFailure
          ? l10n.stateErrorStorage
          : l10n.stateErrorGeneric,
      actionLabel: onRetry == null ? null : l10n.stateRetry,
      onAction: onRetry,
    );
  }

  factory StateView.offline(BuildContext context, {VoidCallback? onRetry}) {
    final l10n = context.l10n;
    return StateView(
      icon: Icons.cloud_off_outlined,
      title: l10n.stateOfflineTitle,
      message: l10n.stateOfflineMessage,
      actionLabel: onRetry == null ? null : l10n.stateRetry,
      onAction: onRetry,
    );
  }

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool _loading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final message = this.message;
    final actionLabel = this.actionLabel;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Semantics(
            liveRegion: _loading,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_loading)
                  const SizedBox.square(
                    dimension: IconSizes.xl,
                    child: CircularProgressIndicator(strokeWidth: Strokes.bold),
                  )
                else
                  ExcludeSemantics(
                    child: Icon(
                      icon,
                      size: IconSizes.hero,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: Spacing.lg),
                Text(
                  title,
                  style: _loading
                      ? context.text.bodyLarge
                      : context.text.titleLarge,
                  textAlign: TextAlign.center,
                ),
                if (message != null) ...[
                  const SizedBox(height: Spacing.sm),
                  Text(
                    message,
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: Spacing.xl),
                  FilledButton.tonal(
                    onPressed: onAction,
                    child: Text(actionLabel),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
