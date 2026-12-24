// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

import 'agent_entities.dart';

/// Pure domain entity representing an LLM provider configuration (BYOK).
@immutable
class LLMProviderConfig {
  final String id;
  final String provider;
  final String apiKey;
  final String baseUrl;
  final bool isActive;

  const LLMProviderConfig({
    this.id = '',
    this.provider = '',
    this.apiKey = '',
    this.baseUrl = '',
    this.isActive = false,
  });

  LLMProviderConfig copyWith({
    String? id,
    String? provider,
    String? apiKey,
    String? baseUrl,
    bool? isActive,
  }) {
    return LLMProviderConfig(
      id: id ?? this.id,
      provider: provider ?? this.provider,
      apiKey: apiKey ?? this.apiKey,
      baseUrl: baseUrl ?? this.baseUrl,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LLMProviderConfig &&
        other.id == id &&
        other.provider == provider &&
        other.apiKey == apiKey &&
        other.baseUrl == baseUrl &&
        other.isActive == isActive;
  }

  @override
  int get hashCode => Object.hash(id, provider, apiKey, baseUrl, isActive);
}

/// Pure domain entity representing a configured LLM model.
@immutable
class LLMModel {
  final String id;
  final String providerId;
  final String modelName;
  final String displayName;
  final bool isActive;
  final DateTime? createdAt;

  const LLMModel({
    this.id = '',
    this.providerId = '',
    this.modelName = '',
    this.displayName = '',
    this.isActive = false,
    this.createdAt,
  });

  LLMModel copyWith({
    String? id,
    String? providerId,
    String? modelName,
    String? displayName,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return LLMModel(
      id: id ?? this.id,
      providerId: providerId ?? this.providerId,
      modelName: modelName ?? this.modelName,
      displayName: displayName ?? this.displayName,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LLMModel &&
        other.id == id &&
        other.providerId == providerId &&
        other.modelName == modelName &&
        other.displayName == displayName &&
        other.isActive == isActive &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, providerId, modelName, displayName, isActive, createdAt);
}

/// Pure domain entity representing an MCP server configuration and runtime state.
@immutable
class MCPServer {
  final String name;
  final String transport;
  final String executionPath;
  final List<String> args;
  final bool isActive;
  final List<ToolDefinition> tools;
  final bool isRunning;
  final String trustStatus;
  final Map<String, String> env;
  final Map<String, String> headers;

  const MCPServer({
    this.name = '',
    this.transport = '',
    this.executionPath = '',
    this.args = const [],
    this.isActive = false,
    this.tools = const [],
    this.isRunning = false,
    this.trustStatus = '',
    this.env = const {},
    this.headers = const {},
  });

  MCPServer copyWith({
    String? name,
    String? transport,
    String? executionPath,
    List<String>? args,
    bool? isActive,
    List<ToolDefinition>? tools,
    bool? isRunning,
    String? trustStatus,
    Map<String, String>? env,
    Map<String, String>? headers,
  }) {
    return MCPServer(
      name: name ?? this.name,
      transport: transport ?? this.transport,
      executionPath: executionPath ?? this.executionPath,
      args: args ?? this.args,
      isActive: isActive ?? this.isActive,
      tools: tools ?? this.tools,
      isRunning: isRunning ?? this.isRunning,
      trustStatus: trustStatus ?? this.trustStatus,
      env: env ?? this.env,
      headers: headers ?? this.headers,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MCPServer &&
        other.name == name &&
        other.transport == transport &&
        other.executionPath == executionPath &&
        listEquals(other.args, args) &&
        other.isActive == isActive &&
        listEquals(other.tools, tools) &&
        other.isRunning == isRunning &&
        other.trustStatus == trustStatus &&
        mapEquals(other.env, env) &&
        mapEquals(other.headers, headers);
  }

  @override
  int get hashCode => Object.hash(
    name,
    transport,
    executionPath,
    Object.hashAll(args),
    isActive,
    Object.hashAll(tools),
    isRunning,
    trustStatus,
    Object.hashAll(env.entries.map((e) => Object.hash(e.key, e.value))),
    Object.hashAll(headers.entries.map((e) => Object.hash(e.key, e.value))),
  );
}

/// Pure domain entity representing system-wide security & sandbox settings.
@immutable
class SecuritySettings {
  final String sandboxMode;
  final String sandboxPath;
  final bool allowFileTools;
  final bool allowTerminalTool;
  final bool requireTerminalHitl;

  const SecuritySettings({
    this.sandboxMode = '',
    this.sandboxPath = '',
    this.allowFileTools = false,
    this.allowTerminalTool = false,
    this.requireTerminalHitl = false,
  });

  SecuritySettings copyWith({
    String? sandboxMode,
    String? sandboxPath,
    bool? allowFileTools,
    bool? allowTerminalTool,
    bool? requireTerminalHitl,
  }) {
    return SecuritySettings(
      sandboxMode: sandboxMode ?? this.sandboxMode,
      sandboxPath: sandboxPath ?? this.sandboxPath,
      allowFileTools: allowFileTools ?? this.allowFileTools,
      allowTerminalTool: allowTerminalTool ?? this.allowTerminalTool,
      requireTerminalHitl: requireTerminalHitl ?? this.requireTerminalHitl,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SecuritySettings &&
        other.sandboxMode == sandboxMode &&
        other.sandboxPath == sandboxPath &&
        other.allowFileTools == allowFileTools &&
        other.allowTerminalTool == allowTerminalTool &&
        other.requireTerminalHitl == requireTerminalHitl;
  }

  @override
  int get hashCode => Object.hash(
    sandboxMode,
    sandboxPath,
    allowFileTools,
    allowTerminalTool,
    requireTerminalHitl,
  );
}

/// Pure domain entity representing an allowlisted safe terminal command pattern.
@immutable
class SafeCommand {
  final String id;
  final String pattern;
  final DateTime? createdAt;

  const SafeCommand({this.id = '', this.pattern = '', this.createdAt});

  SafeCommand copyWith({String? id, String? pattern, DateTime? createdAt}) {
    return SafeCommand(
      id: id ?? this.id,
      pattern: pattern ?? this.pattern,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SafeCommand &&
        other.id == id &&
        other.pattern == pattern &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(id, pattern, createdAt);
}
