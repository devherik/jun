// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/core/widgets/dialog_controllers.dart';

/// Shows a dialog to rename an existing chat session.
void showRenameSessionDialog(BuildContext context, ChatSession session) {
  showDialog<void>(
    context: context,
    builder: (_) => DialogControllers(
      initialTexts: [session.title],
      builder: (dialogCtx, controllers) {
        final titleController = controllers[0];

        return AlertDialog(
          title: const Text(
            'Rename Conversation',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter a new title for this session:',
                style: TextStyle(fontSize: 12, color: JunTheme.textMedium),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: titleController,
                autofocus: true,
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(hintText: 'Session title'),
                onSubmitted: (val) {
                  final text = val.trim();
                  if (text.isNotEmpty) {
                    context.read<ChatBloc>().add(
                      RenameSessionEvent(sessionId: session.id, newTitle: text),
                    );
                    Navigator.of(dialogCtx).pop();
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final text = titleController.text.trim();
                if (text.isNotEmpty) {
                  context.read<ChatBloc>().add(
                    RenameSessionEvent(sessionId: session.id, newTitle: text),
                  );
                  Navigator.of(dialogCtx).pop();
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    ),
  );
}
