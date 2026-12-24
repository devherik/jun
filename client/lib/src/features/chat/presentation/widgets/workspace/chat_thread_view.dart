// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';

import '../../../domain/chat_turn.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/tool_execution_step.dart';
import '../message_bubble.dart';
import 'thinking_indicator_card.dart';

/// Renders the scrollable conversation thread with system prompts, message bubbles, active tool cards, and streaming indicators.
class ChatThreadView extends StatefulWidget {
  final ChatSession activeSession;
  final List<Message> messages;
  final bool isStreaming;
  final String streamingResponse;
  final ToolStartEvent? activeTool;
  final List<ToolExecutionStep> streamingToolSteps;
  final bool showSecondaryThoughts;

  const ChatThreadView({
    super.key,
    required this.activeSession,
    required this.messages,
    required this.isStreaming,
    required this.streamingResponse,
    this.activeTool,
    this.streamingToolSteps = const [],
    this.showSecondaryThoughts = true,
  });

  @override
  State<ChatThreadView> createState() => _ChatThreadViewState();
}

class _ChatThreadViewState extends State<ChatThreadView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollToBottom();
  }

  @override
  void didUpdateWidget(covariant ChatThreadView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isStreaming ||
        widget.messages.length != oldWidget.messages.length ||
        widget.streamingResponse != oldWidget.streamingResponse ||
        widget.streamingToolSteps.length !=
            oldWidget.streamingToolSteps.length ||
        widget.activeTool != oldWidget.activeTool) {
      _scrollToBottom();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final turns = ChatTurn.fromMessages(widget.messages);

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      children: [
        // System prompt warning / notification if overridden
        if (widget.activeSession.systemPromptOverride.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Text(
                'System Prompt Override: "${widget.activeSession.systemPromptOverride}"',
                style: TextStyle(color: Colors.amber.shade900, fontSize: 12),
              ),
            ),
          ),

        // Render structured historical message turns
        ...turns.map((turn) {
          return MessageBubble(
            key: ValueKey(turn.message.id),
            message: turn.message,
            toolSteps: turn.toolSteps,
            showSecondaryThoughts: widget.showSecondaryThoughts,
          );
        }),

        // Render current streaming response & real-time tool executions
        if (widget.isStreaming &&
            (widget.streamingResponse.isNotEmpty ||
                widget.streamingToolSteps.isNotEmpty))
          MessageBubble(
            message: Message(
              sender: 'AGENT',
              content: widget.streamingResponse,
            ),
            toolSteps: widget.streamingToolSteps,
            isTempStreaming: true,
            showSecondaryThoughts: widget.showSecondaryThoughts,
          ),

        // Loading indicator if starting stream and no tools/tokens yet
        if (widget.isStreaming &&
            widget.streamingResponse.isEmpty &&
            widget.streamingToolSteps.isEmpty &&
            widget.activeTool == null)
          const ThinkingIndicatorCard(),
      ],
    );
  }
}
