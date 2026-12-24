// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:jun_client/src/core/theme/theme.dart';

import 'dialogs/new_conversation_dialog.dart';

/// Primary action button to start a new chat session, supporting both full and compact icon representations.
class NewConversationButton extends StatelessWidget {
  final bool isCollapsed;

  const NewConversationButton({super.key, required this.isCollapsed});

  @override
  Widget build(BuildContext context) {
    if (isCollapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Tooltip(
            message: 'New Conversation',
            child: InkWell(
              onTap: () => showNewConversationDialog(context),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  border: Border.all(color: JunTheme.primary),
                  borderRadius: BorderRadius.circular(8),
                  color: JunTheme.primaryLight.withValues(alpha: 0.4),
                ),
                child: const Icon(Icons.add, size: 20, color: JunTheme.primary),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: OutlinedButton.icon(
        onPressed: () => showNewConversationDialog(context),
        icon: const Icon(Icons.add, size: 18),
        label: const Text(
          'New Conversation',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: JunTheme.primary,
          side: const BorderSide(color: JunTheme.primary),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}
