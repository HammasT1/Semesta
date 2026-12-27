import 'package:flutter/material.dart';
import 'package:taxila_one/core/widgets/state_view.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Stand-in for tabs whose features land in a later build phase. Has no
/// actions, so there is nothing to tap that does not work.
class PendingScreen extends StatelessWidget {
  const PendingScreen({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: StateView(
      icon: Icons.construction_outlined,
      title: context.l10n.statePendingTitle,
      message: context.l10n.statePendingMessage,
    ),
  );
}
