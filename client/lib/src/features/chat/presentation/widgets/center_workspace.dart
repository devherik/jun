// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';

import 'workspace/chat_header.dart';
import 'workspace/chat_input_bar.dart';
import 'workspace/chat_thread_view.dart';
import 'workspace/tool_approval_banner.dart';
import 'workspace/workspace_empty_state.dart';

/// Orchestrates the central workspace pane, coordinating header, message thread, and input/approval controls.
class CenterWorkspace extends StatelessWidget {
  const CenterWorkspace({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChatBloc, ChatState>(
      // Only when the error changes: the error stays in the state until the next operation clears
      // it, so reacting to every emission re-showed the same snackbar on each unrelated change
      // (toggling the sidebar, the thoughts panel...).
      listenWhen: (previous, current) =>
          current.error != null &&
          current.error!.isNotEmpty &&
          current.error != previous.error,
      listener: (context, state) {
        if (state.error != null && state.error!.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.error!),
              backgroundColor: Colors.red.shade700,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        final activeSession = state.activeSession;

        if (activeSession == null) {
          return const WorkspaceEmptyState();
        }

        return Container(
          color: JunTheme.bgCanvas,
          child: Column(
            children: [
              // 1. Header (Session title, Model selection, Telemetry, Settings shortcut)
              ChatHeader(
                activeSession: activeSession,
                totalTokens: state.totalTokens,
                totalLLMDurationMs: state.totalLLMDurationMs,
              ),

              // 2. Chat Thread (Message bubbles, streaming responses, tool cards, loader)
              Expanded(
                child: ChatThreadView(
                  activeSession: activeSession,
                  messages: state.messages,
                  isStreaming: state.isStreaming,
                  streamingResponse: state.streamingResponse,
                  activeTool: state.activeTool,
                  streamingToolSteps: state.streamingToolSteps,
                  showSecondaryThoughts: state.showSecondaryThoughts,
                ),
              ),

              // 3. Bottom Control: HITL approval banner stacked above the input bar. The input
              // must stay mounted: replacing it disposed its State, losing the draft and any
              // pending attachments. Sending is already blocked while a workflow streams.
              if (state.pendingApproval != null)
                ToolApprovalBanner(approval: state.pendingApproval!),
              ChatInputBar(
                key: const ValueKey('chat-input-bar'),
                isStreaming: state.isStreaming,
              ),
            ],
          ),
        );
      },
    );
  }
}
