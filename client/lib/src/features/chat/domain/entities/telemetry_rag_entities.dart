// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

/// Pure domain entity representing telemetry for a single LLM invocation.
@immutable
class LLMCallTelemetry {
  final String id;
  final String sessionId;
  final String model;
  final int promptTokens;
  final int completionTokens;
  final int totalTokens;
  final int durationMs;
  final DateTime? createdAt;

  const LLMCallTelemetry({
    this.id = '',
    this.sessionId = '',
    this.model = '',
    this.promptTokens = 0,
    this.completionTokens = 0,
    this.totalTokens = 0,
    this.durationMs = 0,
    this.createdAt,
  });

  bool hasCreatedAt() => createdAt != null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LLMCallTelemetry &&
        other.id == id &&
        other.sessionId == sessionId &&
        other.model == model &&
        other.promptTokens == promptTokens &&
        other.completionTokens == completionTokens &&
        other.totalTokens == totalTokens &&
        other.durationMs == durationMs &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    model,
    promptTokens,
    completionTokens,
    totalTokens,
    durationMs,
    createdAt,
  );
}

/// Pure domain entity representing telemetry for a single tool execution.
@immutable
class ToolCallTelemetry {
  final String id;
  final String sessionId;
  final String llmCallId;
  final String toolName;
  final String arguments;
  final String status;
  final int durationMs;
  final DateTime? createdAt;

  const ToolCallTelemetry({
    this.id = '',
    this.sessionId = '',
    this.llmCallId = '',
    this.toolName = '',
    this.arguments = '',
    this.status = '',
    this.durationMs = 0,
    this.createdAt,
  });

  bool hasCreatedAt() => createdAt != null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ToolCallTelemetry &&
        other.id == id &&
        other.sessionId == sessionId &&
        other.llmCallId == llmCallId &&
        other.toolName == toolName &&
        other.arguments == arguments &&
        other.status == status &&
        other.durationMs == durationMs &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    llmCallId,
    toolName,
    arguments,
    status,
    durationMs,
    createdAt,
  );
}

/// Pure domain entity representing an indexed RAG document.
@immutable
class IndexedDocument {
  final String name;
  final int chunkCount;
  final String createdAt;

  const IndexedDocument({
    this.name = '',
    this.chunkCount = 0,
    this.createdAt = '',
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is IndexedDocument &&
        other.name == name &&
        other.chunkCount == chunkCount &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(name, chunkCount, createdAt);
}

/// Pure domain entity representing a matching document chunk from FTS5 RAG search.
@immutable
class DocumentChunkResult {
  final int id;
  final String documentName;
  final String content;
  final double score;

  const DocumentChunkResult({
    this.id = 0,
    this.documentName = '',
    this.content = '',
    this.score = 0.0,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DocumentChunkResult &&
        other.id == id &&
        other.documentName == documentName &&
        other.content == content &&
        other.score == score;
  }

  @override
  int get hashCode => Object.hash(id, documentName, content, score);
}

/// Pure domain entity wrapping RAG document search results.
@immutable
class SearchDocumentsResponse {
  final List<DocumentChunkResult> results;

  const SearchDocumentsResponse({this.results = const []});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SearchDocumentsResponse &&
        listEquals(other.results, results);
  }

  @override
  int get hashCode => Object.hashAll(results);
}
