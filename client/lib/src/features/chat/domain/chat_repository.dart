// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import '../../../../src/core/utils/result.dart';
import 'entities/entities.dart';

/// Repository interface managing session initialization, lists, messages, and workflows.
///
/// Implemented by infrastructure details, utilizing [DaemonClient] underneath.
abstract interface class ChatRepository {
  /// Initialises a new Chat Session with optional system instructions override.
  Future<Result<ChatSession, Exception>> createSession({
    required String title,
    String systemPromptOverride = '',
  });

  /// Lists all currently registered Chat Sessions.
  Future<Result<List<ChatSession>, Exception>> listSessions();

  /// Deletes a Chat Session by ID.
  Future<Result<void, Exception>> deleteSession(String id);

  /// Renames an existing Chat Session.
  Future<Result<void, Exception>> updateSessionTitle({
    required String id,
    required String title,
  });

  /// Retrieves the history of messages for a specified Session.
  Future<Result<List<Message>, Exception>> getSessionMessages(String sessionId);

  /// Executes an Agent workflow session and exposes a real-time gRPC stream.
  Stream<WorkflowResponse> executeWorkflow({
    required String sessionId,
    required Agent agent,
    String? modelOverride,
    String? userPrompt,
  });

  /// Indexes document raw content.
  Future<Result<void, Exception>> indexDocument({
    required String documentName,
    required String content,
  });

  /// Searches indexed documents using FTS5 lexical BM25 matching.
  Future<Result<SearchDocumentsResponse, Exception>> searchDocuments({
    required String query,
    int maxResults = 10,
  });

  /// Clears all indexed document chunks.
  Future<Result<void, Exception>> clearDocuments();

  /// Lists summary metadata of all currently indexed documents.
  Future<Result<List<IndexedDocument>, Exception>> listDocuments();

  /// Deletes a specific document and purges its RAG FTS5 index.
  Future<Result<void, Exception>> deleteDocument(String documentName);

  /// Resolves a pending tool approval decision.
  Future<Result<void, Exception>> approveToolCall({
    required String approvalId,
    required bool approved,
    bool markSafe = false,
  });

  /// Retrieves recorded LLM turn telemetries for a session.
  Future<Result<List<LLMCallTelemetry>, Exception>> getLLMCalls(
    String sessionId,
  );

  /// Retrieves recorded Tool execution telemetries for a session.
  Future<Result<List<ToolCallTelemetry>, Exception>> getToolCalls(
    String sessionId,
  );
}
