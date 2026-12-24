// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

import '../tool_execution_step.dart';

/// Event emitted when an agent starts executing a tool.
@immutable
class ToolStartEvent {
  final String toolName;
  final String arguments;

  const ToolStartEvent({this.toolName = '', this.arguments = ''});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ToolStartEvent &&
        other.toolName == toolName &&
        other.arguments == arguments;
  }

  @override
  int get hashCode => Object.hash(toolName, arguments);
}

/// Event emitted when an agent completes executing a tool.
@immutable
class ToolCompleteEvent {
  final String toolName;
  final String result;
  final int durationMs;

  /// Outcome reported by the daemon; daemons that predate the field imply success.
  final ToolExecutionStatus status;

  const ToolCompleteEvent({
    this.toolName = '',
    this.result = '',
    this.durationMs = 0,
    this.status = ToolExecutionStatus.success,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ToolCompleteEvent &&
        other.toolName == toolName &&
        other.result == result &&
        other.durationMs == durationMs &&
        other.status == status;
  }

  @override
  int get hashCode => Object.hash(toolName, result, durationMs, status);
}

/// Event emitted when an agent tool invocation requires Human-In-The-Loop approval.
@immutable
class ToolApprovalRequiredEvent {
  final String approvalId;
  final String mcpServerName;
  final String toolName;
  final String arguments;

  const ToolApprovalRequiredEvent({
    this.approvalId = '',
    this.mcpServerName = '',
    this.toolName = '',
    this.arguments = '',
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ToolApprovalRequiredEvent &&
        other.approvalId == approvalId &&
        other.mcpServerName == mcpServerName &&
        other.toolName == toolName &&
        other.arguments == arguments;
  }

  @override
  int get hashCode =>
      Object.hash(approvalId, mcpServerName, toolName, arguments);
}

/// Discriminator for [WorkflowResponse] oneof variants.
// ignore: camel_case_types
enum WorkflowResponse_Event {
  token,
  toolStart,
  toolComplete,
  finalResponse,
  error,
  toolApprovalRequired,
  notSet,
}

/// Pure domain entity representing a single streaming event from `ExecuteAgentWorkflow`.
@immutable
class WorkflowResponse {
  final String token;
  final ToolStartEvent toolStart;
  final ToolCompleteEvent toolComplete;
  final String finalResponse;
  final String error;
  final ToolApprovalRequiredEvent toolApprovalRequired;
  final WorkflowResponse_Event _event;

  const WorkflowResponse({
    String? token,
    ToolStartEvent? toolStart,
    ToolCompleteEvent? toolComplete,
    String? finalResponse,
    String? error,
    ToolApprovalRequiredEvent? toolApprovalRequired,
  }) : token = token ?? '',
       toolStart = toolStart ?? const ToolStartEvent(),
       toolComplete = toolComplete ?? const ToolCompleteEvent(),
       finalResponse = finalResponse ?? '',
       error = error ?? '',
       toolApprovalRequired =
           toolApprovalRequired ?? const ToolApprovalRequiredEvent(),
       _event = token != null
           ? WorkflowResponse_Event.token
           : toolStart != null
           ? WorkflowResponse_Event.toolStart
           : toolComplete != null
           ? WorkflowResponse_Event.toolComplete
           : finalResponse != null
           ? WorkflowResponse_Event.finalResponse
           : error != null
           ? WorkflowResponse_Event.error
           : toolApprovalRequired != null
           ? WorkflowResponse_Event.toolApprovalRequired
           : WorkflowResponse_Event.notSet;

  WorkflowResponse_Event whichEvent() => _event;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WorkflowResponse &&
        other._event == _event &&
        other.token == token &&
        other.toolStart == toolStart &&
        other.toolComplete == toolComplete &&
        other.finalResponse == finalResponse &&
        other.error == error &&
        other.toolApprovalRequired == toolApprovalRequired;
  }

  @override
  int get hashCode => Object.hash(
    _event,
    token,
    toolStart,
    toolComplete,
    finalResponse,
    error,
    toolApprovalRequired,
  );
}
