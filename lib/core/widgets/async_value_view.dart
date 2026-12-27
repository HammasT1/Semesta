import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/core/widgets/state_view.dart';

/// Maps an [AsyncValue] to the designed loading and error states, and to
/// [data] once a value is available. While refreshing, the previous value
/// stays on screen.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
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
    final value = this.value;
    if (value.hasValue) return data(value.requireValue);
    if (value.hasError) {
      return StateView.error(context, error: value.error!, onRetry: onRetry);
    }
    return StateView.loading(context);
  }
}
