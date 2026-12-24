// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

/// Pure domain entity representing an agent tool definition.
@immutable
class ToolDefinition {
  final String name;
  final String description;
  final String inputSchema;

  const ToolDefinition({
    this.name = '',
    this.description = '',
    this.inputSchema = '',
  });

  ToolDefinition copyWith({
    String? name,
    String? description,
    String? inputSchema,
  }) {
    return ToolDefinition(
      name: name ?? this.name,
      description: description ?? this.description,
      inputSchema: inputSchema ?? this.inputSchema,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ToolDefinition &&
        other.name == name &&
        other.description == description &&
        other.inputSchema == inputSchema;
  }

  @override
  int get hashCode => Object.hash(name, description, inputSchema);
}

/// Pure domain entity representing an AI Agent configuration.
@immutable
class Agent {
  final String id;
  final String name;
  final String systemInstructions;
  final List<ToolDefinition> allowedTools;

  const Agent({
    this.id = '',
    this.name = '',
    this.systemInstructions = '',
    this.allowedTools = const [],
  });

  Agent copyWith({
    String? id,
    String? name,
    String? systemInstructions,
    List<ToolDefinition>? allowedTools,
  }) {
    return Agent(
      id: id ?? this.id,
      name: name ?? this.name,
      systemInstructions: systemInstructions ?? this.systemInstructions,
      allowedTools: allowedTools ?? this.allowedTools,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Agent &&
        other.id == id &&
        other.name == name &&
        other.systemInstructions == systemInstructions &&
        listEquals(other.allowedTools, allowedTools);
  }

  @override
  int get hashCode =>
      Object.hash(id, name, systemInstructions, Object.hashAll(allowedTools));
}
