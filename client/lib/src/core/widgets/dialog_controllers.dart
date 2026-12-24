// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';

/// Owns the [TextEditingController]s of a dialog and disposes them with its own [State], i.e. once
/// the dialog's route is gone.
///
/// Controllers created in the function that calls showDialog were never disposed; disposing them
/// when showDialog's future completes is also wrong, since that happens while the dialog is still
/// animating out and its TextFields still use them.
class DialogControllers extends StatefulWidget {
  /// One controller is created per entry, with that initial text.
  final List<String> initialTexts;
  final Widget Function(
    BuildContext context,
    List<TextEditingController> controllers,
  )
  builder;

  const DialogControllers({
    super.key,
    required this.initialTexts,
    required this.builder,
  });

  @override
  State<DialogControllers> createState() => _DialogControllersState();
}

class _DialogControllersState extends State<DialogControllers> {
  late final List<TextEditingController> _controllers = [
    for (final text in widget.initialTexts) TextEditingController(text: text),
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controllers);
}
