// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'entities/entities.dart';
import 'tool_execution_step.dart';

/// Represents a unified conversation turn in the chat thread.
///
/// Combines a primary [Message] (User or Agent) with any preceding [toolSteps]
/// (tool calls, arguments, and raw results) that led to this response.
@immutable
class ChatTurn {
  final Message message;
  final List<ToolExecutionStep> toolSteps;
  final bool isStreaming;

  const ChatTurn({
    required this.message,
    this.toolSteps = const [],
    this.isStreaming = false,
  });

  /// Indicates if this turn contains secondary thoughts or tool invocations.
  bool get hasSecondaryThoughts => toolSteps.isNotEmpty;

  /// Total duration in ms of all tool executions in this turn.
  int get totalToolDurationMs =>
      toolSteps.fold(0, (sum, step) => sum + (step.durationMs ?? 0));

  /// Converts a linear list of raw [Message]s (including tool calls and tool responses)
  /// into structured [ChatTurn] objects.
  static List<ChatTurn> fromMessages(List<Message> messages) {
    final List<ChatTurn> turns = [];
    List<ToolExecutionStep> pendingToolSteps = [];

    for (int i = 0; i < messages.length; i++) {
      final msg = messages[i];

      if (msg.sender == MessageSender.user.value) {
        // If there were any orphan tool steps, flush them
        if (pendingToolSteps.isNotEmpty) {
          turns.add(
            ChatTurn(
              message: Message(
                id: 'orphan-tools-$i',
                sessionId: msg.sessionId,
                sender: MessageSender.agent.value,
                content: '',
              ),
              toolSteps: List.unmodifiable(pendingToolSteps),
            ),
          );
          pendingToolSteps = [];
        }
        turns.add(ChatTurn(message: msg));
      } else if (msg.sender == MessageSender.agent.value &&
          msg.content.startsWith('tool_call:')) {
        // Parse tool_call:{...}
        final rawJson = msg.content.substring('tool_call:'.length);
        String toolName = 'unknown_tool';
        String args = '{}';
        try {
          final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
          toolName = decoded['name']?.toString() ?? 'unknown_tool';
          final rawArgs = decoded['args'];
          if (rawArgs is Map || rawArgs is List) {
            args = jsonEncode(rawArgs);
          } else if (rawArgs != null) {
            args = rawArgs.toString();
          }
        } catch (_) {
          toolName = 'tool_call';
          args = rawJson;
        }

        pendingToolSteps.add(
          ToolExecutionStep(
            id: msg.id.isNotEmpty ? msg.id : 'tool-step-$i',
            toolName: toolName,
            arguments: args,
            status: ToolExecutionStatus.success,
          ),
        );
      } else if (msg.sender == MessageSender.tool.value) {
        // Update the most recent pending tool step with the result
        if (pendingToolSteps.isNotEmpty) {
          final lastIndex = pendingToolSteps.length - 1;
          final lastStep = pendingToolSteps[lastIndex];
          pendingToolSteps[lastIndex] = lastStep.copyWith(
            result: () => msg.content,
            status: ToolExecutionStatus.success,
          );
        } else {
          // Orphan tool message
          pendingToolSteps.add(
            ToolExecutionStep(
              id: msg.id.isNotEmpty ? msg.id : 'tool-res-$i',
              toolName: 'tool_output',
              arguments: '{}',
              result: msg.content,
              status: ToolExecutionStatus.success,
            ),
          );
        }
      } else if (msg.sender == MessageSender.agent.value) {
        // Standard Agent final response
        turns.add(
          ChatTurn(
            message: msg,
            toolSteps: List.unmodifiable(pendingToolSteps),
          ),
        );
        pendingToolSteps = [];
      } else {
        // Other message types (e.g. SYSTEM)
        turns.add(ChatTurn(message: msg));
      }
    }

    // Flush any trailing tool steps if turn ended without a final agent message
    if (pendingToolSteps.isNotEmpty) {
      turns.add(
        ChatTurn(
          message: Message(
            id: 'trailing-tools-${messages.length}',
            sender: MessageSender.agent.value,
            content: '',
          ),
          toolSteps: List.unmodifiable(pendingToolSteps),
        ),
      );
    }

    return turns;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatTurn &&
        other.message == message &&
        listEquals(other.toolSteps, toolSteps) &&
        other.isStreaming == isStreaming;
  }

  @override
  int get hashCode =>
      Object.hash(message, Object.hashAll(toolSteps), isStreaming);
}
