// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/presentation/rag_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/rag_event.dart';
import 'package:jun_client/src/core/widgets/dialog_controllers.dart';

/// Shows a dialog to ingest and index a document into SQLite RAG memory.
void showIndexDocumentDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (_) => DialogControllers(
      initialTexts: ['', ''],
      builder: (dialogCtx, controllers) {
        final nameCtrl = controllers[0];
        final contentCtrl = controllers[1];

        return AlertDialog(
          title: const Text(
            'Index Document in RAG',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Document Name',
                  style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    hintText: 'e.g. system_architecture.md',
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Document Content',
                  style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: contentCtrl,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText: 'Paste markdown/text document here...',
                  ),
                  style: const TextStyle(fontSize: 12),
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
                final name = nameCtrl.text.trim();
                final content = contentCtrl.text.trim();
                if (name.isNotEmpty && content.isNotEmpty) {
                  context.read<RAGBloc>().add(
                    IndexDocumentEvent(name: name, content: content),
                  );
                  Navigator.of(dialogCtx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Document "$name" submitted for RAG indexing.',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
              child: const Text('Index Document'),
            ),
          ],
        );
      },
    ),
  );
}
