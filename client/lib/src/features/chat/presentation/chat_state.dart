// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

import '../domain/entities/entities.dart';
import '../domain/tool_execution_step.dart';

/// Represents the complete UI state for the Chat & Session management screen.
///
/// Keeps track of session lists (for the sidebar), active session message history,
/// loading flags, real-time agent token streaming, active tool indicators,
/// and secondary thoughts (tool execution steps).
class ChatState {
  /// List of all chat sessions for the sidebar list.
  final List<ChatSession> sessions;

  /// The currently selected chat session.
  final ChatSession? activeSession;

  /// Chronological message history for the [activeSession].
  final List<Message> messages;

  /// Global loading flag (e.g., initial boot or switching sessions).
  final bool isLoading;

  /// Indicates if an agent response workflow is currently streaming.
  final bool isStreaming;

  /// Aggregated response text accumulated during real-time stream token events.
  final String streamingResponse;

  /// The tool currently being executed by the agent, if any.
  final ToolStartEvent? activeTool;

  /// Active list of tool executions during the current streaming turn.
  final List<ToolExecutionStep> streamingToolSteps;

  /// User preference to display or collapse/hide secondary thoughts & tool calls.
  final bool showSecondaryThoughts;

  /// A pending tool call approval requested from the daemon (HITL).
  final ToolApprovalRequiredEvent? pendingApproval;

  /// Error message to display, if any operation fails.
  final String? error;

  /// Recorded LLM turn telemetries for the active session.
  final List<LLMCallTelemetry> llmCalls;

  /// Recorded Tool execution telemetries for the active session.
  final List<ToolCallTelemetry> toolCalls;

  /// Flag indicating if telemetry metrics are currently loading.
  final bool isLoadingTelemetry;

  /// User preference to collapse or expand the left sidebar.
  final bool isSidebarCollapsed;

  const ChatState({
    this.sessions = const [],
    this.activeSession,
    this.messages = const [],
    this.isLoading = false,
    this.isStreaming = false,
    this.streamingResponse = '',
    this.activeTool,
    this.streamingToolSteps = const [],
    this.showSecondaryThoughts = true,
    this.pendingApproval,
    this.error,
    this.llmCalls = const [],
    this.toolCalls = const [],
    this.isLoadingTelemetry = false,
    this.isSidebarCollapsed = false,
  });

  /// Total prompt tokens consumed across all turns in the active session.
  int get totalPromptTokens =>
      llmCalls.fold(0, (sum, c) => sum + c.promptTokens);

  /// Total completion tokens consumed across all turns in the active session.
  int get totalCompletionTokens =>
      llmCalls.fold(0, (sum, c) => sum + c.completionTokens);

  /// Total tokens (prompt + completion) consumed in the active session.
  int get totalTokens => llmCalls.fold(0, (sum, c) => sum + c.totalTokens);

  /// Total cumulative duration spent in LLM inference (milliseconds).
  int get totalLLMDurationMs =>
      llmCalls.fold(0, (sum, c) => sum + c.durationMs);

  /// Total cumulative duration spent executing tools (milliseconds).
  int get totalToolDurationMs =>
      toolCalls.fold(0, (sum, t) => sum + t.durationMs);

  /// Factory for the initial state of the app.
  factory ChatState.initial() => const ChatState();

  /// Helper to create a copy of the state with modified fields.
  ChatState copyWith({
    List<ChatSession>? sessions,
    ChatSession? Function()? activeSession,
    List<Message>? messages,
    bool? isLoading,
    bool? isStreaming,
    String? streamingResponse,
    ToolStartEvent? Function()? activeTool,
    List<ToolExecutionStep>? streamingToolSteps,
    bool? showSecondaryThoughts,
    ToolApprovalRequiredEvent? Function()? pendingApproval,
    String? Function()? error,
    List<LLMCallTelemetry>? llmCalls,
    List<ToolCallTelemetry>? toolCalls,
    bool? isLoadingTelemetry,
    bool? isSidebarCollapsed,
  }) {
    return ChatState(
      sessions: sessions ?? this.sessions,
      activeSession: activeSession != null
          ? activeSession()
          : this.activeSession,
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isStreaming: isStreaming ?? this.isStreaming,
      streamingResponse: streamingResponse ?? this.streamingResponse,
      activeTool: activeTool != null ? activeTool() : this.activeTool,
      streamingToolSteps: streamingToolSteps ?? this.streamingToolSteps,
      showSecondaryThoughts:
          showSecondaryThoughts ?? this.showSecondaryThoughts,
      pendingApproval: pendingApproval != null
          ? pendingApproval()
          : this.pendingApproval,
      error: error != null ? error() : this.error,
      llmCalls: llmCalls ?? this.llmCalls,
      toolCalls: toolCalls ?? this.toolCalls,
      isLoadingTelemetry: isLoadingTelemetry ?? this.isLoadingTelemetry,
      isSidebarCollapsed: isSidebarCollapsed ?? this.isSidebarCollapsed,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatState &&
        listEquals(other.sessions, sessions) &&
        other.activeSession == activeSession &&
        listEquals(other.messages, messages) &&
        other.isLoading == isLoading &&
        other.isStreaming == isStreaming &&
        other.streamingResponse == streamingResponse &&
        other.activeTool == activeTool &&
        listEquals(other.streamingToolSteps, streamingToolSteps) &&
        other.showSecondaryThoughts == showSecondaryThoughts &&
        other.pendingApproval == pendingApproval &&
        other.error == error &&
        listEquals(other.llmCalls, llmCalls) &&
        listEquals(other.toolCalls, toolCalls) &&
        other.isLoadingTelemetry == isLoadingTelemetry &&
        other.isSidebarCollapsed == isSidebarCollapsed;
  }

  @override
  int get hashCode {
    return Object.hash(
      Object.hashAll(sessions),
      activeSession,
      Object.hashAll(messages),
      isLoading,
      isStreaming,
      streamingResponse,
      activeTool,
      Object.hashAll(streamingToolSteps),
      showSecondaryThoughts,
      pendingApproval,
      error,
      Object.hashAll(llmCalls),
      Object.hashAll(toolCalls),
      isLoadingTelemetry,
      isSidebarCollapsed,
    );
  }
}
