// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';
import 'package:jun_client/src/core/utils/json_formatter.dart';

/// Status of an individual tool call execution.
enum ToolExecutionStatus { executing, success, failure, rejected }

/// Represents an agent tool execution step (secondary thoughts / tool invocation).
///
/// Encapsulates the tool name, arguments, raw return data, duration, and execution status.
@immutable
class ToolExecutionStep {
  final String id;
  final String toolName;
  final String arguments;
  final String? result;
  final int? durationMs;
  final ToolExecutionStatus status;
  final DateTime timestamp;

  ToolExecutionStep({
    required this.id,
    required this.toolName,
    this.arguments = '{}',
    this.result,
    this.durationMs,
    this.status = ToolExecutionStatus.executing,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Returns formatted arguments string.
  String get formattedArguments => formatPrettyJson(arguments);

  /// Returns formatted result string if available.
  String? get formattedResult =>
      result != null ? formatPrettyJson(result!) : null;

  /// Creates a copy of this step with modified fields.
  ToolExecutionStep copyWith({
    String? id,
    String? toolName,
    String? arguments,
    String? Function()? result,
    int? Function()? durationMs,
    ToolExecutionStatus? status,
    DateTime? timestamp,
  }) {
    return ToolExecutionStep(
      id: id ?? this.id,
      toolName: toolName ?? this.toolName,
      arguments: arguments ?? this.arguments,
      result: result != null ? result() : this.result,
      durationMs: durationMs != null ? durationMs() : this.durationMs,
      status: status ?? this.status,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ToolExecutionStep &&
        other.id == id &&
        other.toolName == toolName &&
        other.arguments == arguments &&
        other.result == result &&
        other.durationMs == durationMs &&
        other.status == status;
  }

  @override
  int get hashCode =>
      Object.hash(id, toolName, arguments, result, durationMs, status);
}
