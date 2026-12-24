// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/src/core/utils/result.dart';
import 'package:jun_client/src/features/chat/domain/chat_repository.dart';
import 'package:jun_client/src/features/chat/domain/chat_turn.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/domain/tool_execution_step.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';

class MockChatRepository extends Mock implements ChatRepository {}

void main() {
  group('ChatBloc Tests', () {
    late MockChatRepository mockRepository;
    late ChatBloc chatBloc;

    final dummySession = ChatSession(id: 'session-123', title: 'New Chat');
    final dummySessionB = ChatSession(id: 'session-456', title: 'Other Chat');
    final dummySessionsList = [dummySession];
    final dummyMessagesList = [
      Message(id: 'm1', sender: 'USER', content: 'hello'),
      Message(id: 'm2', sender: 'AGENT', content: 'hi there'),
    ];

    setUpAll(() {
      registerFallbackValue(Agent());
    });

    setUp(() {
      mockRepository = MockChatRepository();
      when(() => mockRepository.getLLMCalls(any()))
          .thenAnswer((_) async => const Success([]));
      when(() => mockRepository.getToolCalls(any()))
          .thenAnswer((_) async => const Success([]));
      // Default for the post-stream history reload (C-B4): tests that don't care keep the local
      // turn, as if the reload failed.
      when(
        () => mockRepository.getSessionMessages(any()),
      ).thenAnswer((_) async => Failure(Exception('not stubbed in this test')));
      chatBloc = ChatBloc(chatRepository: mockRepository);
    });

    tearDown(() {
      chatBloc.close();
    });

    test('initial state should be ChatState.initial()', () {
      expect(chatBloc.state.sessions, isEmpty);
      expect(chatBloc.state.activeSession, isNull);
      expect(chatBloc.state.isLoading, isFalse);
    });

    blocTest<ChatBloc, ChatState>(
      'emits correct states when LoadSessions is successful',
      build: () {
        when(() => mockRepository.listSessions())
            .thenAnswer((_) async => Success(dummySessionsList));
        return chatBloc;
      },
      act: (bloc) => bloc.add(const LoadSessions()),
      expect: () => [
        const ChatState(isLoading: true),
        ChatState(isLoading: false, sessions: dummySessionsList),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'emits error state when LoadSessions fails',
      build: () {
        when(() => mockRepository.listSessions())
            .thenAnswer((_) async => Failure(Exception('DB Error')));
        return chatBloc;
      },
      act: (bloc) => bloc.add(const LoadSessions()),
      expect: () => [
        const ChatState(isLoading: true),
        const ChatState(isLoading: false, error: 'Exception: DB Error'),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'emits correct states when CreateSession is successful',
      build: () {
        when(
          () => mockRepository.createSession(
            title: 'New Chat',
            systemPromptOverride: '',
          ),
        ).thenAnswer((_) async => Success(dummySession));
        when(() => mockRepository.listSessions())
            .thenAnswer((_) async => Success(dummySessionsList));
        return chatBloc;
      },
      act: (bloc) => bloc.add(const CreateSession(title: 'New Chat')),
      expect: () => [
        const ChatState(isLoading: true),
        ChatState(
          isLoading: false,
          activeSession: dummySession,
          sessions: dummySessionsList,
          messages: const [],
        ),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'emits correct states when SelectSession is successful',
      build: () {
        when(() => mockRepository.getSessionMessages('session-123'))
            .thenAnswer((_) async => Success(dummyMessagesList));
        return chatBloc;
      },
      seed: () =>
          ChatState(sessions: dummySessionsList, activeSession: dummySession),
      act: (bloc) => bloc.add(const SelectSession('session-123')),
      expect: () => [
        ChatState(
          sessions: dummySessionsList,
          activeSession: dummySession,
          isLoading: true,
        ),
        ChatState(
          sessions: dummySessionsList,
          activeSession: dummySession,
          isLoading: false,
          messages: dummyMessagesList,
        ),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'emits correct states when DeleteSession is successful',
      build: () {
        when(() => mockRepository.deleteSession('session-123'))
            .thenAnswer((_) async => const Success(null));
        when(() => mockRepository.listSessions())
            .thenAnswer((_) async => const Success([]));
        return chatBloc;
      },
      seed: () => ChatState(
        sessions: dummySessionsList,
        activeSession: dummySession,
        messages: dummyMessagesList,
      ),
      act: (bloc) => bloc.add(const DeleteSession('session-123')),
      expect: () => [
        ChatState(
          sessions: dummySessionsList,
          activeSession: dummySession,
          messages: dummyMessagesList,
          isLoading: true,
        ),
        const ChatState(
          sessions: [],
          activeSession: null,
          messages: [],
          isLoading: false,
        ),
      ],
    );

    final renamedSession = ChatSession(
      id: 'session-123',
      title: 'Renamed Chat Title',
    );

    blocTest<ChatBloc, ChatState>(
      'emits correct states and reloads updated session when RenameSessionEvent is successful',
      build: () {
        when(
          () => mockRepository.updateSessionTitle(
            id: 'session-123',
            title: 'Renamed Chat Title',
          ),
        ).thenAnswer((_) async => const Success(null));
        when(() => mockRepository.listSessions())
            .thenAnswer((_) async => Success([renamedSession]));
        return chatBloc;
      },
      seed: () => ChatState(
        sessions: dummySessionsList,
        activeSession: dummySession,
        messages: dummyMessagesList,
      ),
      act: (bloc) => bloc.add(
        const RenameSessionEvent(
          sessionId: 'session-123',
          newTitle: 'Renamed Chat Title',
        ),
      ),
      expect: () => [
        ChatState(
          sessions: dummySessionsList,
          activeSession: dummySession,
          messages: dummyMessagesList,
          isLoading: true,
        ),
        ChatState(
          sessions: [renamedSession],
          activeSession: renamedSession,
          messages: dummyMessagesList,
          isLoading: false,
        ),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'handles executeWorkflow stream updates during SendMessage',
      build: () {
        final controller = StreamController<WorkflowResponse>();
        when(
          () => mockRepository.executeWorkflow(
            sessionId: 'session-123',
            agent: any(named: 'agent'),
            modelOverride: any(named: 'modelOverride'),
            userPrompt: any(named: 'userPrompt'),
          ),
        ).thenAnswer((_) => controller.stream);

        // Schedule events on the controller
        Future.delayed(const Duration(milliseconds: 10), () {
          controller.add(WorkflowResponse(token: 'Hello'));
        });
        Future.delayed(const Duration(milliseconds: 20), () {
          controller.add(WorkflowResponse(token: ' world'));
        });
        Future.delayed(const Duration(milliseconds: 30), () {
          controller.close();
        });

        return chatBloc;
      },
      seed: () =>
          ChatState(sessions: dummySessionsList, activeSession: dummySession),
      act: (bloc) => bloc.add(
        SendMessage(
          content: 'ping',
          agent: Agent(id: 'agent-1'),
        ),
      ),
      skip: 1, // Skip the initial local user message insertion state to focus on stream outcomes
      wait: const Duration(milliseconds: 50),
      verify: (bloc) {
        expect(bloc.state.isStreaming, isFalse);
        expect(bloc.state.streamingResponse, isEmpty);
        expect(
          bloc.state.messages.length,
          equals(2),
        ); // User message + Agent response
        expect(bloc.state.messages.first.content, equals('ping'));
        expect(bloc.state.messages.last.content, equals('Hello world'));
        expect(bloc.state.messages.last.sender, equals('AGENT'));
      },
    );

    blocTest<ChatBloc, ChatState>(
      'handles executeWorkflow with finalResponse stream event during SendMessage',
      build: () {
        final controller = StreamController<WorkflowResponse>();
        when(
          () => mockRepository.executeWorkflow(
            sessionId: 'session-123',
            agent: any(named: 'agent'),
            modelOverride: any(named: 'modelOverride'),
            userPrompt: any(named: 'userPrompt'),
          ),
        ).thenAnswer((_) => controller.stream);

        Future.delayed(const Duration(milliseconds: 10), () {
          controller.add(
            WorkflowResponse(finalResponse: 'Gemini response text'),
          );
        });
        Future.delayed(const Duration(milliseconds: 20), () {
          controller.close();
        });

        return chatBloc;
      },
      seed: () =>
          ChatState(sessions: dummySessionsList, activeSession: dummySession),
      act: (bloc) => bloc.add(
        SendMessage(
          content: 'oi',
          agent: Agent(id: 'agent-1'),
        ),
      ),
      skip: 1,
      wait: const Duration(milliseconds: 50),
      verify: (bloc) {
        expect(bloc.state.isStreaming, isFalse);
        expect(bloc.state.streamingResponse, isEmpty);
        expect(bloc.state.messages.length, equals(2));
        expect(bloc.state.messages.first.content, equals('oi'));
        expect(
          bloc.state.messages.last.content,
          equals('Gemini response text'),
        );
        expect(bloc.state.messages.last.sender, equals('AGENT'));
      },
    );

    group('tool steps after the stream completes (C-B4)', () {
      final persisted = [
        Message(
          id: 'u1',
          sessionId: 'session-123',
          sender: 'USER',
          content: 'list files',
        ),
        Message(
          id: 'a1',
          sessionId: 'session-123',
          sender: 'AGENT',
          content: 'tool_call:{"name":"list_directory","args":{"path":"."}}',
        ),
        Message(
          id: 't1',
          sessionId: 'session-123',
          sender: 'TOOL',
          content: '["a.txt"]',
        ),
        Message(
          id: 'a2',
          sessionId: 'session-123',
          sender: 'AGENT',
          content: 'One file: a.txt',
        ),
      ];

      blocTest<ChatBloc, ChatState>(
        'reloads the persisted turn so the tool steps survive the end of streaming',
        build: () {
          final controller = StreamController<WorkflowResponse>();
          when(
            () => mockRepository.executeWorkflow(
              sessionId: 'session-123',
              agent: any(named: 'agent'),
              modelOverride: any(named: 'modelOverride'),
              userPrompt: any(named: 'userPrompt'),
            ),
          ).thenAnswer((_) => controller.stream);
          when(() => mockRepository.getSessionMessages('session-123'))
              .thenAnswer((_) async => Success(persisted));
          Future.delayed(const Duration(milliseconds: 5), () {
            controller.add(
              WorkflowResponse(
                toolStart: ToolStartEvent(
                  toolName: 'list_directory',
                  arguments: '{"path":"."}',
                ),
              ),
            );
            controller.add(
              WorkflowResponse(
                toolComplete: ToolCompleteEvent(
                  toolName: 'list_directory',
                  result: '["a.txt"]',
                ),
              ),
            );
            controller.add(WorkflowResponse(finalResponse: 'One file: a.txt'));
            controller.close();
          });
          return chatBloc;
        },
        seed: () =>
            ChatState(sessions: dummySessionsList, activeSession: dummySession),
        act: (bloc) => bloc.add(
          SendMessage(
            content: 'list files',
            agent: Agent(id: 'agent-1'),
          ),
        ),
        wait: const Duration(milliseconds: 50),
        verify: (bloc) {
          final turns = ChatTurn.fromMessages(bloc.state.messages);
          // Used to keep only [temp user, temp agent]: the card shown while streaming vanished.
          expect(turns.last.toolSteps, hasLength(1));
          expect(turns.last.toolSteps.single.toolName, 'list_directory');
          expect(bloc.state.messages.map((m) => m.id), [
            'u1',
            'a1',
            't1',
            'a2',
          ]);
        },
      );

      blocTest<ChatBloc, ChatState>(
        'keeps the local turn if the reload fails',
        build: () {
          final controller = StreamController<WorkflowResponse>();
          when(
            () => mockRepository.executeWorkflow(
              sessionId: 'session-123',
              agent: any(named: 'agent'),
              modelOverride: any(named: 'modelOverride'),
              userPrompt: any(named: 'userPrompt'),
            ),
          ).thenAnswer((_) => controller.stream);
          when(() => mockRepository.getSessionMessages('session-123'))
              .thenAnswer((_) async => Failure(Exception('daemon busy')));
          Future.delayed(const Duration(milliseconds: 5), () {
            controller.add(WorkflowResponse(finalResponse: 'answer'));
            controller.close();
          });
          return chatBloc;
        },
        seed: () =>
            ChatState(sessions: dummySessionsList, activeSession: dummySession),
        act: (bloc) => bloc.add(
          SendMessage(
            content: 'q',
            agent: Agent(id: 'agent-1'),
          ),
        ),
        wait: const Duration(milliseconds: 50),
        verify: (bloc) {
          expect(bloc.state.messages.map((m) => m.content), ['q', 'answer']);
          expect(bloc.state.error, isNull);
        },
      );
    });

    group('out-of-order responses (C-B3)', () {
      final sessionA = ChatSession(id: 'session-A', title: 'A');
      final sessionB = ChatSession(id: 'session-B', title: 'B');
      final messagesA = [Message(id: 'a1', sender: 'USER', content: 'from A')];
      final messagesB = [Message(id: 'b1', sender: 'USER', content: 'from B')];

      blocTest<ChatBloc, ChatState>(
        'the latest SelectSession wins even if an earlier one answers last',
        build: () {
          final slowA = Completer<Result<List<Message>, Exception>>();
          when(() => mockRepository.getSessionMessages('session-A'))
              .thenAnswer((_) => slowA.future);
          when(() => mockRepository.getSessionMessages('session-B'))
              .thenAnswer((_) async => Success(messagesB));
          Future.delayed(
            const Duration(milliseconds: 30),
            () => slowA.complete(Success(messagesA)),
          );
          return chatBloc;
        },
        seed: () => ChatState(sessions: [sessionA, sessionB]),
        act: (bloc) async {
          bloc.add(const SelectSession('session-A'));
          await Future<void>.delayed(const Duration(milliseconds: 5));
          bloc.add(const SelectSession('session-B'));
        },
        wait: const Duration(milliseconds: 60),
        verify: (bloc) {
          // Used to end on session A's messages while B was the one the user clicked last.
          expect(bloc.state.activeSession?.id, 'session-B');
          expect(bloc.state.messages, messagesB);
          expect(bloc.state.isLoading, isFalse);
        },
      );

      blocTest<ChatBloc, ChatState>(
        'the latest LoadSessionTelemetry wins, including the global ("") scope',
        build: () {
          final slowA = Completer<Result<List<LLMCallTelemetry>, Exception>>();
          when(() => mockRepository.getLLMCalls('session-A'))
              .thenAnswer((_) => slowA.future);
          when(() => mockRepository.getLLMCalls('')).thenAnswer(
            (_) async => Success([LLMCallTelemetry(id: 'global-call')]),
          );
          Future.delayed(
            const Duration(milliseconds: 30),
            () => slowA.complete(Success([LLMCallTelemetry(id: 'a-call')])),
          );
          return chatBloc;
        },
        act: (bloc) async {
          bloc.add(const LoadSessionTelemetry('session-A'));
          await Future<void>.delayed(const Duration(milliseconds: 5));
          bloc.add(const LoadSessionTelemetry(''));
        },
        wait: const Duration(milliseconds: 60),
        verify: (bloc) {
          expect(bloc.state.llmCalls.map((c) => c.id), ['global-call']);
          expect(bloc.state.isLoadingTelemetry, isFalse);
        },
      );
    });

    group('a stream that ends clears a pending tool approval (C-B8)', () {
      final pending = ToolApprovalRequiredEvent(
        approvalId: 'app-1',
        mcpServerName: 'terminal',
        toolName: 'run_terminal_command',
      );
      ChatState streamingWithApproval() => ChatState(
        sessions: dummySessionsList,
        activeSession: dummySession,
        isStreaming: true,
        pendingApproval: pending,
        activeTool: ToolStartEvent(toolName: 'run_terminal_command'),
      );

      for (final entry in <String, ChatEvent Function()>{
        'transport error': () => StreamErrorOccurred(Exception('daemon gone')),
        'stream completion': () => const StreamCompleted(),
        'workflow error frame': () =>
            ReceiveStreamUpdate(WorkflowResponse(error: 'boom')),
      }.entries) {
        blocTest<ChatBloc, ChatState>(
          'on ${entry.key}, the approval banner and active tool are cleared',
          build: () => chatBloc,
          seed: streamingWithApproval,
          act: (bloc) => bloc.add(entry.value()),
          verify: (bloc) {
            // A stale banner would hide the input and send ApproveToolCall to a gate that
            // no longer exists.
            expect(bloc.state.pendingApproval, isNull);
            expect(bloc.state.activeTool, isNull);
            expect(bloc.state.isStreaming, isFalse);
          },
        );
      }
    });

    group('session switching during an in-flight stream (C-B2)', () {
      blocTest<ChatBloc, ChatState>(
        'switching to a different session abandons the stream and resets streaming UI state',
        build: () {
          final controller = StreamController<WorkflowResponse>();
          when(
            () => mockRepository.executeWorkflow(
              sessionId: 'session-123',
              agent: any(named: 'agent'),
              modelOverride: any(named: 'modelOverride'),
              userPrompt: any(named: 'userPrompt'),
            ),
          ).thenAnswer((_) => controller.stream);
          when(() => mockRepository.getSessionMessages('session-456'))
              .thenAnswer((_) async => const Success(<Message>[]));
          addTearDown(controller.close);
          return chatBloc;
        },
        seed: () => ChatState(
          sessions: [dummySession, dummySessionB],
          activeSession: dummySession,
        ),
        act: (bloc) async {
          bloc.add(
            SendMessage(
              content: 'hi',
              agent: Agent(id: 'agent-1'),
            ),
          );
          await Future.delayed(const Duration(milliseconds: 5));
          bloc.add(const SelectSession('session-456'));
          await Future.delayed(const Duration(milliseconds: 5));
          // A frame for the abandoned session that was already queued before the switch took
          // effect (e.g. a token pushed right before SelectSession was processed) must still be
          // dropped, not rendered into whatever session is active by the time it's handled.
          bloc.add(
            ReceiveStreamUpdate(
              WorkflowResponse(token: 'leaked into the wrong session'),
              sessionId: 'session-123',
            ),
          );
        },
        wait: const Duration(milliseconds: 30),
        verify: (bloc) {
          expect(bloc.state.activeSession?.id, 'session-456');
          expect(bloc.state.isStreaming, isFalse);
          expect(bloc.state.streamingResponse, isEmpty);
          expect(bloc.state.messages, isEmpty);
        },
      );

      blocTest<ChatBloc, ChatState>(
        'a completion frame for an abandoned session does not append a stray message',
        build: () {
          final controller = StreamController<WorkflowResponse>();
          when(
            () => mockRepository.executeWorkflow(
              sessionId: 'session-123',
              agent: any(named: 'agent'),
              modelOverride: any(named: 'modelOverride'),
              userPrompt: any(named: 'userPrompt'),
            ),
          ).thenAnswer((_) => controller.stream);
          when(() => mockRepository.getSessionMessages('session-456'))
              .thenAnswer((_) async => const Success(<Message>[]));
          addTearDown(controller.close);
          return chatBloc;
        },
        seed: () => ChatState(
          sessions: [dummySession, dummySessionB],
          activeSession: dummySession,
        ),
        act: (bloc) async {
          bloc.add(
            SendMessage(
              content: 'hi',
              agent: Agent(id: 'agent-1'),
            ),
          );
          await Future.delayed(const Duration(milliseconds: 5));
          bloc.add(const SelectSession('session-456'));
          await Future.delayed(const Duration(milliseconds: 5));
          bloc.add(
            ReceiveStreamUpdate(
              WorkflowResponse(token: 'answer for session-123'),
              sessionId: 'session-123',
            ),
          );
          bloc.add(StreamCompleted(sessionId: 'session-123'));
        },
        wait: const Duration(milliseconds: 30),
        verify: (bloc) {
          expect(bloc.state.activeSession?.id, 'session-456');
          expect(bloc.state.messages, isEmpty);
        },
      );

      blocTest<ChatBloc, ChatState>(
        'reselecting the session that is streaming keeps receiving its updates',
        build: () {
          final controller = StreamController<WorkflowResponse>();
          when(
            () => mockRepository.executeWorkflow(
              sessionId: 'session-123',
              agent: any(named: 'agent'),
              modelOverride: any(named: 'modelOverride'),
              userPrompt: any(named: 'userPrompt'),
            ),
          ).thenAnswer((_) => controller.stream);
          when(() => mockRepository.getSessionMessages('session-123'))
              .thenAnswer((_) async => const Success(<Message>[]));
          addTearDown(controller.close);
          return chatBloc;
        },
        seed: () =>
            ChatState(sessions: dummySessionsList, activeSession: dummySession),
        act: (bloc) async {
          bloc.add(
            SendMessage(
              content: 'ping',
              agent: Agent(id: 'agent-1'),
            ),
          );
          await Future.delayed(const Duration(milliseconds: 5));
          bloc.add(const SelectSession('session-123'));
          await Future.delayed(const Duration(milliseconds: 5));
          bloc.add(
            ReceiveStreamUpdate(
              WorkflowResponse(token: 'still flowing'),
              sessionId: 'session-123',
            ),
          );
        },
        wait: const Duration(milliseconds: 30),
        verify: (bloc) {
          expect(bloc.state.streamingResponse, contains('still flowing'));
        },
      );

      blocTest<ChatBloc, ChatState>(
        'deleting the session that is streaming abandons it and resets streaming UI state',
        build: () {
          final controller = StreamController<WorkflowResponse>();
          when(
            () => mockRepository.executeWorkflow(
              sessionId: 'session-123',
              agent: any(named: 'agent'),
              modelOverride: any(named: 'modelOverride'),
              userPrompt: any(named: 'userPrompt'),
            ),
          ).thenAnswer((_) => controller.stream);
          when(() => mockRepository.deleteSession('session-123'))
              .thenAnswer((_) async => const Success(null));
          when(() => mockRepository.listSessions())
              .thenAnswer((_) async => const Success(<ChatSession>[]));
          addTearDown(controller.close);
          return chatBloc;
        },
        seed: () =>
            ChatState(sessions: dummySessionsList, activeSession: dummySession),
        act: (bloc) async {
          bloc.add(
            SendMessage(
              content: 'ping',
              agent: Agent(id: 'agent-1'),
            ),
          );
          await Future.delayed(const Duration(milliseconds: 5));
          bloc.add(const DeleteSession('session-123'));
          await Future.delayed(const Duration(milliseconds: 5));
          bloc.add(
            ReceiveStreamUpdate(
              WorkflowResponse(token: 'leaked after delete'),
              sessionId: 'session-123',
            ),
          );
        },
        wait: const Duration(milliseconds: 30),
        verify: (bloc) {
          expect(bloc.state.isStreaming, isFalse);
          expect(bloc.state.streamingResponse, isEmpty);
        },
      );

      blocTest<ChatBloc, ChatState>(
        'creating a session while another is streaming abandons the previous stream',
        build: () {
          final controller = StreamController<WorkflowResponse>();
          when(
            () => mockRepository.executeWorkflow(
              sessionId: 'session-123',
              agent: any(named: 'agent'),
              modelOverride: any(named: 'modelOverride'),
              userPrompt: any(named: 'userPrompt'),
            ),
          ).thenAnswer((_) => controller.stream);
          when(
            () => mockRepository.createSession(
              title: 'New Chat',
              systemPromptOverride: '',
            ),
          ).thenAnswer((_) async => Success(dummySessionB));
          when(() => mockRepository.listSessions())
              .thenAnswer((_) async => Success([dummySession, dummySessionB]));
          addTearDown(controller.close);
          return chatBloc;
        },
        seed: () =>
            ChatState(sessions: dummySessionsList, activeSession: dummySession),
        act: (bloc) async {
          bloc.add(
            SendMessage(
              content: 'ping',
              agent: Agent(id: 'agent-1'),
            ),
          );
          await Future.delayed(const Duration(milliseconds: 5));
          bloc.add(const CreateSession(title: 'New Chat'));
          await Future.delayed(const Duration(milliseconds: 5));
          bloc.add(
            ReceiveStreamUpdate(
              WorkflowResponse(token: 'leaked into the new session'),
              sessionId: 'session-123',
            ),
          );
        },
        wait: const Duration(milliseconds: 30),
        verify: (bloc) {
          expect(bloc.state.activeSession?.id, 'session-456');
          expect(bloc.state.isStreaming, isFalse);
          expect(bloc.state.streamingResponse, isEmpty);
        },
      );
    });

    blocTest<ChatBloc, ChatState>(
      'emits correct state when toolApprovalRequired stream event is received',
      build: () => chatBloc,
      act: (bloc) => bloc.add(
        ReceiveStreamUpdate(
          WorkflowResponse(
            toolApprovalRequired: ToolApprovalRequiredEvent(
              approvalId: 'app-1',
              mcpServerName: 'fs',
              toolName: 'read',
              arguments: '{}',
            ),
          ),
        ),
      ),
      expect: () => [
        ChatState(
          pendingApproval: ToolApprovalRequiredEvent(
            approvalId: 'app-1',
            mcpServerName: 'fs',
            toolName: 'read',
            arguments: '{}',
          ),
        ),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'emits correct state and calls repository when ResolveToolApproval is successful',
      build: () {
        when(
          () => mockRepository.approveToolCall(
            approvalId: 'app-1',
            approved: true,
          ),
        ).thenAnswer((_) async => const Success(null));
        return chatBloc;
      },
      seed: () => ChatState(
        pendingApproval: ToolApprovalRequiredEvent(approvalId: 'app-1'),
      ),
      act: (bloc) => bloc.add(
        const ResolveToolApproval(approvalId: 'app-1', approved: true),
      ),
      expect: () => [const ChatState(pendingApproval: null)],
      verify: (_) {
        verify(
          () => mockRepository.approveToolCall(
            approvalId: 'app-1',
            approved: true,
          ),
        ).called(1);
      },
    );

    blocTest<ChatBloc, ChatState>(
      'emits correct telemetry metrics on LoadSessionTelemetry',
      build: () {
        when(() => mockRepository.getLLMCalls('session-123')).thenAnswer(
          (_) async => Success([
            LLMCallTelemetry(
              id: 'call-1',
              sessionId: 'session-123',
              model: 'gemini-1.5-flash',
              promptTokens: 120,
              completionTokens: 80,
              totalTokens: 200,
            ),
          ]),
        );
        when(() => mockRepository.getToolCalls('session-123')).thenAnswer(
          (_) async => Success([
            ToolCallTelemetry(
              id: 'tool-1',
              sessionId: 'session-123',
              toolName: 'read_file',
              status: 'SUCCESS',
            ),
          ]),
        );
        return chatBloc;
      },
      seed: () =>
          ChatState(sessions: dummySessionsList, activeSession: dummySession),
      act: (bloc) => bloc.add(const LoadSessionTelemetry('session-123')),
      expect: () => [
        ChatState(
          sessions: dummySessionsList,
          activeSession: dummySession,
          isLoadingTelemetry: true,
        ),
        ChatState(
          sessions: dummySessionsList,
          activeSession: dummySession,
          isLoadingTelemetry: false,
          llmCalls: [
            LLMCallTelemetry(
              id: 'call-1',
              sessionId: 'session-123',
              model: 'gemini-1.5-flash',
              promptTokens: 120,
              completionTokens: 80,
              totalTokens: 200,
            ),
          ],
          toolCalls: [
            ToolCallTelemetry(
              id: 'tool-1',
              sessionId: 'session-123',
              toolName: 'read_file',
              status: 'SUCCESS',
            ),
          ],
        ),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'toggles secondary thoughts visibility on ToggleSecondaryThoughtsVisibility',
      build: () => chatBloc,
      act: (bloc) {
        bloc.add(const ToggleSecondaryThoughtsVisibility());
        bloc.add(const ToggleSecondaryThoughtsVisibility(show: true));
      },
      expect: () => [
        const ChatState(showSecondaryThoughts: false),
        const ChatState(showSecondaryThoughts: true),
      ],
    );

    blocTest<ChatBloc, ChatState>(
      'accumulates and updates streamingToolSteps on toolStart and toolComplete stream events',
      build: () => chatBloc,
      act: (bloc) {
        bloc.add(
          ReceiveStreamUpdate(
            WorkflowResponse(
              toolStart: ToolStartEvent(
                toolName: 'rag_search',
                arguments: '{"query":"clean architecture"}',
              ),
            ),
          ),
        );
        bloc.add(
          ReceiveStreamUpdate(
            WorkflowResponse(
              toolComplete: ToolCompleteEvent(
                toolName: 'rag_search',
                result: '{"matches": 3}',
                durationMs: 125,
              ),
            ),
          ),
        );
      },
      verify: (bloc) {
        expect(bloc.state.streamingToolSteps.length, 1);
        final step = bloc.state.streamingToolSteps.first;
        expect(step.toolName, 'rag_search');
        expect(step.arguments, '{"query":"clean architecture"}');
        expect(step.result, '{"matches": 3}');
        expect(step.durationMs, 125);
        expect(step.status.name, 'success');
        expect(bloc.state.activeTool, isNull);
      },
    );

    for (final outcome in [
      ToolExecutionStatus.failure,
      ToolExecutionStatus.rejected,
    ]) {
      blocTest<ChatBloc, ChatState>(
        'marks the streaming tool step as ${outcome.name} when the daemon reports it',
        build: () => chatBloc,
        act: (bloc) {
          bloc.add(
            ReceiveStreamUpdate(
              WorkflowResponse(
                toolStart: ToolStartEvent(toolName: 'run_terminal_command'),
              ),
            ),
          );
          bloc.add(
            ReceiveStreamUpdate(
              WorkflowResponse(
                toolComplete: ToolCompleteEvent(
                  toolName: 'run_terminal_command',
                  result: 'Terminal command execution rejected by user',
                  status: outcome,
                ),
              ),
            ),
          );
        },
        verify: (bloc) {
          // Previously every completed tool rendered as success, hiding failures and denials.
          expect(bloc.state.streamingToolSteps.single.status, outcome);
        },
      );
    }

    blocTest<ChatBloc, ChatState>(
      'toggles and sets sidebar collapse state',
      build: () => chatBloc,
      act: (bloc) {
        bloc.add(const ToggleSidebarCollapse());
        bloc.add(const SetSidebarCollapsed(false));
      },
      expect: () => [
        const ChatState(isSidebarCollapsed: true),
        const ChatState(isSidebarCollapsed: false),
      ],
    );
  });
}
