// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';

import 'chat_bloc.dart';
import 'chat_event.dart';
import 'widgets/center_workspace.dart';
import 'widgets/left_sidebar.dart';
import 'widgets/settings/settings_dialog.dart';

/// Main Chat feature view.
///
/// Composes the 2-pane clean desktop workspace and listens for shortcuts (Settings: Cmd/Ctrl + ,, Sidebar: Cmd/Ctrl + B).
class ChatView extends StatelessWidget {
  const ChatView({super.key});

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.comma, meta: true): () {
          showSettingsDialog(context);
        },
        const SingleActivator(LogicalKeyboardKey.comma, control: true): () {
          showSettingsDialog(context);
        },
        const SingleActivator(LogicalKeyboardKey.keyB, meta: true): () {
          context.read<ChatBloc>().add(const ToggleSidebarCollapse());
        },
        const SingleActivator(LogicalKeyboardKey.keyB, control: true): () {
          context.read<ChatBloc>().add(const ToggleSidebarCollapse());
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Row(
            children: [
              // 1. Sidebar Panel (UUID sessions, sidecar health, new chat)
              const LeftSidebar(),
              const VerticalDivider(width: 1),

              // 2. Chat Panel (Markdown-bubble lists, streaming responses, ReAct logs)
              Expanded(
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // On wider screens (e.g. >= 1000px), constrain workspace width to ~70%
                      // to optimize line lengths for comfortable reading.
                      final isBigScreen = constraints.maxWidth >= 1000;
                      final targetWidth = isBigScreen
                          ? constraints.maxWidth * 0.7
                          : constraints.maxWidth;

                      return Container(
                        width: targetWidth,
                        decoration: BoxDecoration(
                          border: isBigScreen
                              ? const Border.symmetric(
                                  vertical: BorderSide(color: JunTheme.border),
                                )
                              : null,
                        ),
                        child: const CenterWorkspace(),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
