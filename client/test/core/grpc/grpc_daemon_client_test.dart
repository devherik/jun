// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:jun_client/src/core/config/app_config.dart';
import 'package:jun_client/src/core/grpc/grpc_daemon_client.dart';
import 'package:jun_client/src/core/grpc/generated/daemon.pbgrpc.dart';

// Helper to wrap Futures into gRPC ResponseFutures
class FakeClientCall<Q, R> extends Fake implements ClientCall<Q, R> {
  final Future<R> _future;

  FakeClientCall(this._future);

  @override
  Stream<R> get response => Stream.fromFuture(_future);
}

class FakeResponseFuture<R> extends ResponseFuture<R> {
  FakeResponseFuture(Future<R> future)
    : super(FakeClientCall<dynamic, R>(future));
}

// A Fake/Mock implementation of the generated DaemonServiceClient
class FakeDaemonServiceClient extends Fake implements DaemonServiceClient {
  CreateSessionRequest? lastCreateSessionRequest;
  CallOptions? lastCreateSessionOptions;
  CreateSessionResponse? nextCreateSessionResponse;
  IndexDocumentRequest? lastIndexDocumentRequest;
  CallOptions? lastIndexDocumentOptions;
  Object? errorToThrow;

  @override
  ResponseFuture<CreateSessionResponse> createSession(
    CreateSessionRequest request, {
    CallOptions? options,
  }) {
    lastCreateSessionRequest = request;
    lastCreateSessionOptions = options;
    if (errorToThrow != null) {
      return FakeResponseFuture(Future.error(errorToThrow!));
    }
    return FakeResponseFuture(
      Future.value(nextCreateSessionResponse ?? CreateSessionResponse()),
    );
  }

  @override
  ResponseFuture<Empty> indexDocument(
    IndexDocumentRequest request, {
    CallOptions? options,
  }) {
    lastIndexDocumentRequest = request;
    lastIndexDocumentOptions = options;
    if (errorToThrow != null) {
      return FakeResponseFuture(Future.error(errorToThrow!));
    }
    return FakeResponseFuture(Future.value(Empty()));
  }
}

class FakeClientChannel extends Fake implements ClientChannel {
  bool isShutdown = false;

  @override
  Future<void> shutdown() async {
    isShutdown = true;
  }
}

void main() {
  group('GrpcDaemonClient Tests', () {
    late FakeDaemonServiceClient fakeServiceClient;
    late FakeClientChannel fakeChannel;
    late GrpcDaemonClient client;

    setUp(() {
      fakeServiceClient = FakeDaemonServiceClient();
      fakeChannel = FakeClientChannel();
      client = GrpcDaemonClient.test(
        channel: fakeChannel,
        serviceClient: fakeServiceClient,
      );
    });

    test(
      'should call createSession with correct parameters and return response',
      () async {
        // Arrange
        final expectedSession = ChatSession(
          id: 'session-123',
          title: 'Test Session',
          systemPromptOverride: 'Be helpful',
        );
        fakeServiceClient.nextCreateSessionResponse = CreateSessionResponse(
          session: expectedSession,
        );

        // Act
        final result = await client.createSession(
          title: 'Test Session',
          systemPromptOverride: 'Be helpful',
        );

        // Assert
        expect(fakeServiceClient.lastCreateSessionRequest, isNotNull);
        expect(
          fakeServiceClient.lastCreateSessionRequest!.title,
          equals('Test Session'),
        );
        expect(
          fakeServiceClient.lastCreateSessionRequest!.systemPromptOverride,
          equals('Be helpful'),
        );
        expect(result.session.id, equals('session-123'));
        expect(result.session.title, equals('Test Session'));
        expect(
          fakeServiceClient.lastCreateSessionOptions?.timeout,
          equals(const Duration(seconds: 15)),
        );
      },
    );

    test('should properly handle and propagate GrpcError', () async {
      // Arrange
      fakeServiceClient.errorToThrow = GrpcError.notFound('Session not found');

      // Act & Assert
      expect(
        () => client.createSession(title: 'Fail Session'),
        throwsA(isA<GrpcError>()),
      );
    });

    test('should call indexDocument with correct parameters', () async {
      // Act
      await client.indexDocument(
        documentName: 'doc.txt',
        content: 'hello world',
      );

      // Assert
      expect(fakeServiceClient.lastIndexDocumentRequest, isNotNull);
      expect(
        fakeServiceClient.lastIndexDocumentRequest!.documentName,
        equals('doc.txt'),
      );
      expect(
        fakeServiceClient.lastIndexDocumentRequest!.content,
        equals('hello world'),
      );
      expect(
        fakeServiceClient.lastIndexDocumentOptions?.timeout,
        equals(const Duration(seconds: 30)),
      );
    });

    test(
      'should call shutdown on the channel when shutdown is called',
      () async {
        // Act
        await client.shutdown();

        // Assert
        expect(fakeChannel.isShutdown, isTrue);
      },
    );
  });

  test('connects to the configured IPv4 loopback address (TD-10)', () async {
    // It used to default to "localhost", which can resolve to ::1 where the daemon does not listen.
    final client = GrpcDaemonClient();
    addTearDown(client.shutdown);
    expect(client.channelHost, '127.0.0.1');
    expect(client.channelPort, 50051);

    final custom = GrpcDaemonClient(
      config: const AppConfig(devMode: false, port: 50999),
    );
    addTearDown(custom.shutdown);
    expect(custom.channelPort, 50999);
  });
}
