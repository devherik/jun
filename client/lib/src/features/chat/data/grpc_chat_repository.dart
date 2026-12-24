// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import '../../../../src/core/utils/result.dart';
import '../../../../src/core/grpc/daemon_client.dart';
import '../domain/chat_repository.dart';
import '../domain/entities/entities.dart';
import 'mappers/daemon_mapper.dart';

/// Concrete implementation of [ChatRepository] that delegates to [DaemonClient],
/// maps protobuf payloads to pure domain entities, and wraps results in [Result].
class GrpcChatRepository implements ChatRepository {
  final DaemonClient _client;

  GrpcChatRepository(this._client);

  @override
  Future<Result<ChatSession, Exception>> createSession({
    required String title,
    String systemPromptOverride = '',
  }) async {
    try {
      final response = await _client.createSession(
        title: title,
        systemPromptOverride: systemPromptOverride,
      );
      return Success(DaemonMapper.toDomainSession(response.session));
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<List<ChatSession>, Exception>> listSessions() async {
    try {
      final response = await _client.listSessions();
      return Success(
        response.sessions
            .map(DaemonMapper.toDomainSession)
            .toList(growable: false),
      );
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteSession(String id) async {
    try {
      await _client.deleteSession(id);
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> updateSessionTitle({
    required String id,
    required String title,
  }) async {
    try {
      await _client.updateSessionTitle(id: id, title: title);
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<List<Message>, Exception>> getSessionMessages(
    String sessionId,
  ) async {
    try {
      final response = await _client.getSessionMessages(sessionId);
      return Success(
        response.messages
            .map(DaemonMapper.toDomainMessage)
            .toList(growable: false),
      );
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Stream<WorkflowResponse> executeWorkflow({
    required String sessionId,
    required Agent agent,
    String? modelOverride,
    String? userPrompt,
  }) {
    return _client
        .executeWorkflow(
          sessionId: sessionId,
          agent: DaemonMapper.toProtoAgent(agent),
          modelOverride: modelOverride,
          userPrompt: userPrompt,
        )
        .map(DaemonMapper.toDomainWorkflowResponse);
  }

  @override
  Future<Result<void, Exception>> indexDocument({
    required String documentName,
    required String content,
  }) async {
    try {
      await _client.indexDocument(documentName: documentName, content: content);
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<SearchDocumentsResponse, Exception>> searchDocuments({
    required String query,
    int maxResults = 10,
  }) async {
    try {
      final response = await _client.searchDocuments(
        query: query,
        maxResults: maxResults,
      );
      return Success(DaemonMapper.toDomainSearchDocumentsResponse(response));
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> clearDocuments() async {
    try {
      await _client.clearDocuments();
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<List<IndexedDocument>, Exception>> listDocuments() async {
    try {
      final response = await _client.listDocuments();
      return Success(
        response.documents
            .map(DaemonMapper.toDomainIndexedDocument)
            .toList(growable: false),
      );
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteDocument(String documentName) async {
    try {
      await _client.deleteDocument(documentName);
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<void, Exception>> approveToolCall({
    required String approvalId,
    required bool approved,
    bool markSafe = false,
  }) async {
    try {
      await _client.approveToolCall(
        approvalId: approvalId,
        approved: approved,
        markSafe: markSafe,
      );
      return const Success(null);
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<List<LLMCallTelemetry>, Exception>> getLLMCalls(
    String sessionId,
  ) async {
    try {
      final response = await _client.getLLMCalls(sessionId);
      return Success(
        response.calls
            .map(DaemonMapper.toDomainLLMCallTelemetry)
            .toList(growable: false),
      );
    } on Exception catch (e) {
      return Failure(e);
    }
  }

  @override
  Future<Result<List<ToolCallTelemetry>, Exception>> getToolCalls(
    String sessionId,
  ) async {
    try {
      final response = await _client.getToolCalls(sessionId);
      return Success(
        response.calls
            .map(DaemonMapper.toDomainToolCallTelemetry)
            .toList(growable: false),
      );
    } on Exception catch (e) {
      return Failure(e);
    }
  }
}
