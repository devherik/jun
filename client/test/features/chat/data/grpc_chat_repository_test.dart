// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:jun_client/src/core/grpc/daemon_client.dart';
import 'package:jun_client/src/core/grpc/generated/daemon.pbgrpc.dart' as pb;
import 'package:jun_client/src/core/utils/result.dart';
import 'package:jun_client/src/features/chat/data/grpc_chat_repository.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart'
    as domain;

// Fake DaemonClient implementation to simulate daemon responses and failures
class FakeDaemonClient extends Fake implements DaemonClient {
  pb.CreateSessionResponse? nextCreateSessionResponse;
  pb.ListSessionsResponse? nextListSessionsResponse;
  pb.GetSessionMessagesResponse? nextGetSessionMessagesResponse;
  Object? errorToThrow;

  @override
  Future<pb.CreateSessionResponse> createSession({
    required String title,
    String systemPromptOverride = '',
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    return nextCreateSessionResponse ?? pb.CreateSessionResponse();
  }

  @override
  Future<pb.ListSessionsResponse> listSessions() async {
    if (errorToThrow != null) throw errorToThrow!;
    return nextListSessionsResponse ?? pb.ListSessionsResponse();
  }

  @override
  Future<pb.GetSessionMessagesResponse> getSessionMessages(
    String sessionId,
  ) async {
    if (errorToThrow != null) throw errorToThrow!;
    return nextGetSessionMessagesResponse ?? pb.GetSessionMessagesResponse();
  }

  @override
  Future<void> deleteSession(String id) async {
    if (errorToThrow != null) throw errorToThrow!;
  }

  String? lastUpdatedSessionId;
  String? lastUpdatedTitle;

  @override
  Future<void> updateSessionTitle({
    required String id,
    required String title,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastUpdatedSessionId = id;
    lastUpdatedTitle = title;
  }

  pb.IndexDocumentRequest? lastIndexDocumentRequest;
  pb.SearchDocumentsRequest? lastSearchDocumentsRequest;
  pb.SearchDocumentsResponse? nextSearchDocumentsResponse;
  bool clearDocumentsCalled = false;

  @override
  Future<void> indexDocument({
    required String documentName,
    required String content,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastIndexDocumentRequest = pb.IndexDocumentRequest(
      documentName: documentName,
      content: content,
    );
  }

  @override
  Future<pb.SearchDocumentsResponse> searchDocuments({
    required String query,
    int maxResults = 10,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastSearchDocumentsRequest = pb.SearchDocumentsRequest(
      query: query,
      maxResults: maxResults,
    );
    return nextSearchDocumentsResponse ?? pb.SearchDocumentsResponse();
  }

  @override
  Future<void> clearDocuments() async {
    if (errorToThrow != null) throw errorToThrow!;
    clearDocumentsCalled = true;
  }

  pb.GetLLMCallsResponse? nextGetLLMCallsResponse;
  pb.GetToolCallsResponse? nextGetToolCallsResponse;

  @override
  Future<pb.GetLLMCallsResponse> getLLMCalls(String sessionId) async {
    if (errorToThrow != null) throw errorToThrow!;
    return nextGetLLMCallsResponse ?? pb.GetLLMCallsResponse();
  }

  @override
  Future<pb.GetToolCallsResponse> getToolCalls(String sessionId) async {
    if (errorToThrow != null) throw errorToThrow!;
    return nextGetToolCallsResponse ?? pb.GetToolCallsResponse();
  }

  @override
  Stream<pb.WorkflowResponse> executeWorkflow({
    required String sessionId,
    required pb.Agent agent,
    String? modelOverride,
    String? userPrompt,
  }) {
    if (errorToThrow != null) throw errorToThrow!;
    return Stream.fromIterable([
      pb.WorkflowResponse(token: 'Hello'),
      pb.WorkflowResponse(token: ' World'),
    ]);
  }
}

void main() {
  group('GrpcChatRepository Tests', () {
    late FakeDaemonClient fakeDaemonClient;
    late GrpcChatRepository repository;

    setUp(() {
      fakeDaemonClient = FakeDaemonClient();
      repository = GrpcChatRepository(fakeDaemonClient);
    });

    test(
      'createSession should return Success when daemon call is successful',
      () async {
        final expectedSession = pb.ChatSession(id: '123', title: 'Test');
        fakeDaemonClient.nextCreateSessionResponse = pb.CreateSessionResponse(
          session: expectedSession,
        );

        final result = await repository.createSession(title: 'Test');

        expect(result, isA<Success<domain.ChatSession, Exception>>());
        expect((result as Success).value.id, equals('123'));
      },
    );

    test(
      'createSession should return Failure when daemon throws GrpcError',
      () async {
        fakeDaemonClient.errorToThrow = GrpcError.unavailable('Daemon down');

        final result = await repository.createSession(title: 'Test');

        expect(result, isA<Failure<domain.ChatSession, Exception>>());
        expect((result as Failure).exception, isA<GrpcError>());
      },
    );

    test('listSessions should return Success with session list', () async {
      final sessions = [pb.ChatSession(id: '1'), pb.ChatSession(id: '2')];
      fakeDaemonClient.nextListSessionsResponse = pb.ListSessionsResponse(
        sessions: sessions,
      );

      final result = await repository.listSessions();

      expect(result, isA<Success<List<domain.ChatSession>, Exception>>());
      expect((result as Success).value.length, equals(2));
    });

    test(
      'getSessionMessages should return Success with message list',
      () async {
        final messages = [pb.Message(id: 'm1', content: 'hi')];
        fakeDaemonClient.nextGetSessionMessagesResponse =
            pb.GetSessionMessagesResponse(messages: messages);

        final result = await repository.getSessionMessages('session-123');

        expect(result, isA<Success<List<domain.Message>, Exception>>());
        expect((result as Success).value.first.id, equals('m1'));
      },
    );

    test(
      'deleteSession should return Success when call is successful',
      () async {
        final result = await repository.deleteSession('session-123');
        expect(result, isA<Success<void, Exception>>());
      },
    );

    test('updateSessionTitle should return Success and invoke client with correct params', () async {
      final result = await repository.updateSessionTitle(
        id: 'session-123',
        title: 'Renamed Session',
      );

      expect(result, isA<Success<void, Exception>>());
      expect(fakeDaemonClient.lastUpdatedSessionId, equals('session-123'));
      expect(fakeDaemonClient.lastUpdatedTitle, equals('Renamed Session'));
    });

    test('executeWorkflow should return Stream of WorkflowResponses', () async {
      final stream = repository.executeWorkflow(
        sessionId: 'session-123',
        agent: const domain.Agent(id: 'agent-1'),
      );

      final events = await stream.toList();
      expect(events.length, equals(2));
      expect(events[0].token, equals('Hello'));
      expect(events[1].token, equals(' World'));
    });

    group('RAG connection tests', () {
      test(
        'indexDocument returns Success when daemon indexes successfully',
        () async {
          final result = await repository.indexDocument(
            documentName: 'doc.txt',
            content: 'test data',
          );
          expect(result, isA<Success<void, Exception>>());
          expect(
            fakeDaemonClient.lastIndexDocumentRequest!.documentName,
            equals('doc.txt'),
          );
          expect(
            fakeDaemonClient.lastIndexDocumentRequest!.content,
            equals('test data'),
          );
        },
      );

      test('searchDocuments returns Success and search results', () async {
        fakeDaemonClient.nextSearchDocumentsResponse =
            pb.SearchDocumentsResponse(
              results: [
                pb.DocumentChunkResult(
                  id: 1,
                  documentName: 'doc.txt',
                  content: 'chunk data',
                  score: 0.1,
                ),
              ],
            );

        final result = await repository.searchDocuments(query: 'search query');
        expect(
          result,
          isA<Success<domain.SearchDocumentsResponse, Exception>>(),
        );
        final response =
            (result as Success<domain.SearchDocumentsResponse, Exception>)
                .value;
        expect(response.results.length, equals(1));
        expect(response.results[0].content, equals('chunk data'));
      });

      test(
        'clearDocuments returns Success when daemon clears successfully',
        () async {
          final result = await repository.clearDocuments();
          expect(result, isA<Success<void, Exception>>());
          expect(fakeDaemonClient.clearDocumentsCalled, isTrue);
        },
      );

      test(
        'indexDocument returns Failure when daemon throws exception',
        () async {
          fakeDaemonClient.errorToThrow = Exception('gRPC Error');
          final result = await repository.indexDocument(
            documentName: 'doc.txt',
            content: 'test data',
          );
          expect(result, isA<Failure<void, Exception>>());
        },
      );

      test('getLLMCalls returns Success with list of LLM calls', () async {
        fakeDaemonClient.nextGetLLMCallsResponse = pb.GetLLMCallsResponse(
          calls: [
            pb.LLMCallTelemetry(
              id: 'call-1',
              sessionId: 's-1',
              model: 'gemini-1.5-flash',
              promptTokens: 100,
              completionTokens: 50,
              totalTokens: 150,
              durationMs: $fixnum.Int64(350),
            ),
          ],
        );

        final result = await repository.getLLMCalls('s-1');
        expect(
          result,
          isA<Success<List<domain.LLMCallTelemetry>, Exception>>(),
        );
        final calls =
            (result as Success<List<domain.LLMCallTelemetry>, Exception>).value;
        expect(calls.length, equals(1));
        expect(calls[0].totalTokens, equals(150));
      });

      test('getToolCalls returns Success with list of Tool calls', () async {
        fakeDaemonClient.nextGetToolCallsResponse = pb.GetToolCallsResponse(
          calls: [
            pb.ToolCallTelemetry(
              id: 'tool-1',
              sessionId: 's-1',
              toolName: 'read_file',
              status: 'SUCCESS',
              durationMs: $fixnum.Int64(120),
            ),
          ],
        );

        final result = await repository.getToolCalls('s-1');
        expect(
          result,
          isA<Success<List<domain.ToolCallTelemetry>, Exception>>(),
        );
        final calls =
            (result as Success<List<domain.ToolCallTelemetry>, Exception>)
                .value;
        expect(calls.length, equals(1));
        expect(calls[0].toolName, equals('read_file'));
      });
    });
  });
}
