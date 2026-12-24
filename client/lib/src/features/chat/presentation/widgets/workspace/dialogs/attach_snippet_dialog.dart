// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/core/widgets/dialog_controllers.dart';

/// Shows a dialog to attach a code or context snippet into the prompt.
void showAttachSnippetDialog(
  BuildContext context, {
  required ValueChanged<String> onSnippetFormatted,
}) {
  showDialog<void>(
    context: context,
    builder: (_) => DialogControllers(
      initialTexts: ['', ''],
      builder: (dialogCtx, controllers) {
        final nameCtrl = controllers[0];
        final contentCtrl = controllers[1];

        return AlertDialog(
          title: const Text(
            'Attach Context Snippet',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Snippet Title / File Name (optional)',
                  style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    hintText: 'e.g. schema.sql, config.json',
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Content',
                  style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: contentCtrl,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText: 'Paste code or context here...',
                  ),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final content = contentCtrl.text.trim();
                if (content.isNotEmpty) {
                  final label = nameCtrl.text.trim().isEmpty
                      ? 'context'
                      : nameCtrl.text.trim();
                  onSnippetFormatted('\n```context: $label\n$content\n```\n');
                  Navigator.of(dialogCtx).pop();
                }
              },
              child: const Text('Attach'),
            ),
          ],
        );
      },
    ),
  );
}
