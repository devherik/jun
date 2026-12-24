// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import '../domain/entities/entities.dart';

/// Sealed class defining all events dispatched to [ChatBloc].
sealed class ChatEvent {
  const ChatEvent();
}

/// Dispatched to load all sessions from the repository.
class LoadSessions extends ChatEvent {
  const LoadSessions();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoadSessions && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Dispatched to create a new session.
class CreateSession extends ChatEvent {
  final String title;
  final String systemPromptOverride;

  const CreateSession({required this.title, this.systemPromptOverride = ''});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateSession &&
          runtimeType == other.runtimeType &&
          title == other.title &&
          systemPromptOverride == other.systemPromptOverride;

  @override
  int get hashCode => title.hashCode ^ systemPromptOverride.hashCode;
}

/// Dispatched to select a specific session and load its message history.
class SelectSession extends ChatEvent {
  final String sessionId;

  const SelectSession(this.sessionId);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SelectSession &&
          runtimeType == other.runtimeType &&
          sessionId == other.sessionId;

  @override
  int get hashCode => sessionId.hashCode;
}

/// Dispatched to delete a session.
class DeleteSession extends ChatEvent {
  final String sessionId;

  const DeleteSession(this.sessionId);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeleteSession &&
          runtimeType == other.runtimeType &&
          sessionId == other.sessionId;

  @override
  int get hashCode => sessionId.hashCode;
}

/// Dispatched to rename an existing session title.
class RenameSessionEvent extends ChatEvent {
  final String sessionId;
  final String newTitle;

  const RenameSessionEvent({required this.sessionId, required this.newTitle});
}

/// Dispatched when the user submits a message prompt to the agent.
class SendMessage extends ChatEvent {
  final String content;
  final Agent agent;
  final String? modelOverride;

  const SendMessage({
    required this.content,
    required this.agent,
    this.modelOverride,
  });
}

/// Dispatched internally as stream frames are received from [ChatRepository.executeWorkflow].
///
/// [sessionId] identifies the session the workflow was started for, so the bloc can tell a frame
/// belonging to a generation the user has since navigated away from and discard it instead of
/// rendering it into whatever session happens to be active when the frame is processed. Left
/// `null` when dispatched directly (e.g. in tests exercising the handler in isolation), which
/// opts out of that check.
class ReceiveStreamUpdate extends ChatEvent {
  final WorkflowResponse response;
  final String? sessionId;

  const ReceiveStreamUpdate(this.response, {this.sessionId});
}

/// Dispatched internally when the workflow execution stream encounters an error.
///
/// See [ReceiveStreamUpdate] for the meaning of [sessionId].
class StreamErrorOccurred extends ChatEvent {
  final Object error;
  final String? sessionId;

  const StreamErrorOccurred(this.error, {this.sessionId});
}

/// Dispatched internally when the workflow execution stream completes.
///
/// See [ReceiveStreamUpdate] for the meaning of [sessionId].
class StreamCompleted extends ChatEvent {
  final String? sessionId;

  const StreamCompleted({this.sessionId});
}

/// Dispatched when the user submits an approval/rejection decision for a tool call.
class ResolveToolApproval extends ChatEvent {
  final String approvalId;
  final bool approved;
  final bool markSafe;

  const ResolveToolApproval({
    required this.approvalId,
    required this.approved,
    this.markSafe = false,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResolveToolApproval &&
          runtimeType == other.runtimeType &&
          approvalId == other.approvalId &&
          approved == other.approved &&
          markSafe == other.markSafe;

  @override
  int get hashCode =>
      approvalId.hashCode ^ approved.hashCode ^ markSafe.hashCode;
}

/// Dispatched to load recorded telemetry metrics (tokens, latencies, tool logs) for a session.
class LoadSessionTelemetry extends ChatEvent {
  final String sessionId;

  const LoadSessionTelemetry(this.sessionId);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoadSessionTelemetry &&
          runtimeType == other.runtimeType &&
          sessionId == other.sessionId;

  @override
  int get hashCode => sessionId.hashCode;
}

/// Dispatched to toggle user visibility of agent secondary thoughts / tool calls.
class ToggleSecondaryThoughtsVisibility extends ChatEvent {
  final bool? show;

  const ToggleSecondaryThoughtsVisibility({this.show});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ToggleSecondaryThoughtsVisibility &&
          runtimeType == other.runtimeType &&
          show == other.show;

  @override
  int get hashCode => show.hashCode;
}

/// Dispatched to toggle user visibility of the left sidebar between expanded and rail modes.
class ToggleSidebarCollapse extends ChatEvent {
  const ToggleSidebarCollapse();
}

/// Dispatched to explicitly set the collapsed state of the left sidebar.
class SetSidebarCollapsed extends ChatEvent {
  final bool isCollapsed;

  const SetSidebarCollapsed(this.isCollapsed);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SetSidebarCollapsed &&
          runtimeType == other.runtimeType &&
          isCollapsed == other.isCollapsed;

  @override
  int get hashCode => isCollapsed.hashCode;
}
