// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/chat_repository.dart';
import '../domain/entities/entities.dart';
import '../domain/tool_execution_step.dart';
import 'chat_event.dart';
import 'chat_state.dart';

/// State orchestrator managing session logic and real-time token stream handling.
class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final ChatRepository chatRepository;
  StreamSubscription<WorkflowResponse>? _workflowSubscription;

  /// The session the in-flight [_workflowSubscription] was started for, or `null` when no
  /// workflow is currently streaming. Only one workflow can stream at a time (see
  /// [_onSendMessage]), so this uniquely identifies it.
  String? _streamingSessionId;

  /// Bloc handlers run concurrently, so responses can arrive out of order: selecting session A
  /// then B could end on A's messages if A answered last. Each load takes a generation number and
  /// only the latest one may emit. SelectSession also writes the telemetry fields, so it bumps
  /// [_telemetryGeneration] too (the telemetry view's "" scope means all sessions, so results
  /// cannot simply be matched against the active session).
  int _selectGeneration = 0;
  int _telemetryGeneration = 0;

  ChatBloc({required this.chatRepository}) : super(ChatState.initial()) {
    on<LoadSessions>(_onLoadSessions);
    on<CreateSession>(_onCreateSession);
    on<SelectSession>(_onSelectSession);
    on<DeleteSession>(_onDeleteSession);
    on<RenameSessionEvent>(_onRenameSession);
    on<SendMessage>(_onSendMessage);
    on<ReceiveStreamUpdate>(_onReceiveStreamUpdate);
    on<StreamErrorOccurred>(_onStreamErrorOccurred);
    on<StreamCompleted>(_onStreamCompleted);
    on<ResolveToolApproval>(_onResolveToolApproval);
    on<LoadSessionTelemetry>(_onLoadSessionTelemetry);
    on<ToggleSecondaryThoughtsVisibility>(_onToggleSecondaryThoughtsVisibility);
    on<ToggleSidebarCollapse>(_onToggleSidebarCollapse);
    on<SetSidebarCollapsed>(_onSetSidebarCollapsed);
  }

  Future<void> _onLoadSessions(
    LoadSessions event,
    Emitter<ChatState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: () => null));
    final result = await chatRepository.listSessions();
    result.when(
      onSuccess: (sessions) =>
          emit(state.copyWith(isLoading: false, sessions: sessions)),
      onFailure: (exception) => emit(
        state.copyWith(isLoading: false, error: () => exception.toString()),
      ),
    );
  }

  Future<void> _onCreateSession(
    CreateSession event,
    Emitter<ChatState> emit,
  ) async {
    // A brand new session can never be the one currently streaming, so any in-flight generation
    // necessarily belongs to a session the user is navigating away from.
    final abandoning = _detachWorkflowStreamUnless(null);
    emit(
      _resetStreamingIfAbandoning(
        state.copyWith(isLoading: true, error: () => null),
        abandoning,
      ),
    );
    final result = await chatRepository.createSession(
      title: event.title,
      systemPromptOverride: event.systemPromptOverride,
    );

    await result.when(
      onSuccess: (session) async {
        final listResult = await chatRepository.listSessions();
        listResult.when(
          onSuccess: (sessions) {
            emit(
              state.copyWith(
                isLoading: false,
                activeSession: () => session,
                sessions: sessions,
                messages: const [],
                llmCalls: const [],
                toolCalls: const [],
              ),
            );
          },
          onFailure: (exception) {
            emit(
              state.copyWith(
                isLoading: false,
                activeSession: () => session,
                error: () => exception.toString(),
              ),
            );
          },
        );
      },
      onFailure: (exception) async {
        emit(
          state.copyWith(isLoading: false, error: () => exception.toString()),
        );
      },
    );
  }

  Future<void> _onSelectSession(
    SelectSession event,
    Emitter<ChatState> emit,
  ) async {
    // Switching to a different session while one is streaming must stop rendering it here: the
    // response keeps generating and gets persisted server-side regardless, but this client should
    // no longer show it in the session the user has navigated away from (see _detachWorkflowStream).
    final abandoning = _detachWorkflowStreamUnless(event.sessionId);
    emit(
      _resetStreamingIfAbandoning(
        state.copyWith(isLoading: true, error: () => null),
        abandoning,
      ),
    );

    final activeSession = state.sessions.firstWhere(
      (s) => s.id == event.sessionId,
      orElse: () => ChatSession(id: event.sessionId),
    );
    final generation = ++_selectGeneration;
    final telemetryGeneration = ++_telemetryGeneration;

    // Issued together rather than one after another.
    final messagesFuture = chatRepository.getSessionMessages(event.sessionId);
    final llmFuture = chatRepository.getLLMCalls(event.sessionId);
    final toolFuture = chatRepository.getToolCalls(event.sessionId);
    final result = await messagesFuture;
    final llmResult = await llmFuture;
    final toolResult = await toolFuture;

    // A newer selection superseded this one; it owns the state (and clears isLoading).
    if (generation != _selectGeneration) return;
    final telemetryCurrent = telemetryGeneration == _telemetryGeneration;

    List<LLMCallTelemetry> llmCalls = const [];
    List<ToolCallTelemetry> toolCalls = const [];
    llmResult.when(onSuccess: (calls) => llmCalls = calls, onFailure: (_) {});
    toolResult.when(onSuccess: (calls) => toolCalls = calls, onFailure: (_) {});

    result.when(
      onSuccess: (messages) => emit(
        state.copyWith(
          isLoading: false,
          activeSession: () => activeSession,
          messages: messages,
          llmCalls: telemetryCurrent ? llmCalls : null,
          toolCalls: telemetryCurrent ? toolCalls : null,
          isLoadingTelemetry: telemetryCurrent ? false : null,
        ),
      ),
      onFailure: (exception) => emit(
        state.copyWith(isLoading: false, error: () => exception.toString()),
      ),
    );
  }

  Future<void> _onDeleteSession(
    DeleteSession event,
    Emitter<ChatState> emit,
  ) async {
    // Deleting the session that is currently streaming must abandon that generation: there will
    // be nowhere left to persist or display it. Deleting any other session leaves an in-flight
    // stream elsewhere untouched.
    final abandoning = _streamingSessionId == event.sessionId;
    if (abandoning) _detachWorkflowStream();
    emit(
      _resetStreamingIfAbandoning(
        state.copyWith(isLoading: true, error: () => null),
        abandoning,
      ),
    );
    final result = await chatRepository.deleteSession(event.sessionId);

    await result.when(
      onSuccess: (_) async {
        final listResult = await chatRepository.listSessions();
        listResult.when(
          onSuccess: (sessions) {
            final wasActiveSession = state.activeSession?.id == event.sessionId;
            emit(
              state.copyWith(
                isLoading: false,
                sessions: sessions,
                activeSession: wasActiveSession ? () => null : null,
                messages: wasActiveSession ? const [] : null,
              ),
            );
          },
          onFailure: (exception) {
            emit(
              state.copyWith(
                isLoading: false,
                error: () => exception.toString(),
              ),
            );
          },
        );
      },
      onFailure: (exception) async {
        emit(
          state.copyWith(isLoading: false, error: () => exception.toString()),
        );
      },
    );
  }

  Future<void> _onRenameSession(
    RenameSessionEvent event,
    Emitter<ChatState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: () => null));
    final result = await chatRepository.updateSessionTitle(
      id: event.sessionId,
      title: event.newTitle,
    );

    await result.when(
      onSuccess: (_) async {
        final listResult = await chatRepository.listSessions();
        listResult.when(
          onSuccess: (sessions) {
            ChatSession? updatedActive = state.activeSession;
            if (updatedActive != null && updatedActive.id == event.sessionId) {
              final found = sessions.where((s) => s.id == event.sessionId);
              if (found.isNotEmpty) {
                updatedActive = found.first;
              }
            }
            emit(
              state.copyWith(
                isLoading: false,
                sessions: sessions,
                activeSession: updatedActive != null
                    ? () => updatedActive
                    : null,
              ),
            );
          },
          onFailure: (exception) {
            emit(
              state.copyWith(
                isLoading: false,
                error: () => exception.toString(),
              ),
            );
          },
        );
      },
      onFailure: (exception) async {
        emit(
          state.copyWith(isLoading: false, error: () => exception.toString()),
        );
      },
    );
  }

  Future<void> _onSendMessage(
    SendMessage event,
    Emitter<ChatState> emit,
  ) async {
    if (state.activeSession == null) {
      emit(state.copyWith(error: () => 'No active session selected'));
      return;
    }

    final userMessage = Message(
      id: 'temp-user-${DateTime.now().millisecondsSinceEpoch}',
      sessionId: state.activeSession!.id,
      sender: MessageSender.user.value,
      content: event.content,
    );

    emit(
      state.copyWith(
        messages: [...state.messages, userMessage],
        isStreaming: true,
        streamingResponse: '',
        streamingToolSteps: const [],
        activeTool: () => null,
        pendingApproval: () => null,
        error: () => null,
      ),
    );

    final sessionId = state.activeSession!.id;
    _workflowSubscription?.cancel();
    _streamingSessionId = sessionId;
    _workflowSubscription = chatRepository
        .executeWorkflow(
          sessionId: sessionId,
          agent: event.agent,
          modelOverride: event.modelOverride,
          userPrompt: event.content,
        )
        .listen(
          (response) =>
              add(ReceiveStreamUpdate(response, sessionId: sessionId)),
          onError: (error) =>
              add(StreamErrorOccurred(error, sessionId: sessionId)),
          onDone: () => add(StreamCompleted(sessionId: sessionId)),
        );
  }

  void _onReceiveStreamUpdate(
    ReceiveStreamUpdate event,
    Emitter<ChatState> emit,
  ) {
    // Discard frames from a generation the user has since navigated away from (see
    // _isCurrentStream); otherwise a stray frame queued right before the switch would still
    // render into whatever session is active by the time this handler runs.
    if (!_isCurrentStream(event.sessionId)) return;

    switch (event.response.whichEvent()) {
      case WorkflowResponse_Event.token:
        emit(
          state.copyWith(
            streamingResponse: state.streamingResponse + event.response.token,
          ),
        );
        break;
      case WorkflowResponse_Event.toolStart:
        final start = event.response.toolStart;
        final newStep = ToolExecutionStep(
          id: 'streaming-tool-${state.streamingToolSteps.length}',
          toolName: start.toolName,
          arguments: start.arguments,
          status: ToolExecutionStatus.executing,
        );
        emit(
          state.copyWith(
            activeTool: () => start,
            streamingToolSteps: [...state.streamingToolSteps, newStep],
          ),
        );
        break;
      case WorkflowResponse_Event.toolComplete:
        final complete = event.response.toolComplete;
        final updatedSteps = List<ToolExecutionStep>.of(
          state.streamingToolSteps,
        );
        final matchIdx = updatedSteps.lastIndexWhere(
          (s) =>
              s.toolName == complete.toolName &&
              s.status == ToolExecutionStatus.executing,
        );
        if (matchIdx != -1) {
          updatedSteps[matchIdx] = updatedSteps[matchIdx].copyWith(
            result: () => complete.result,
            durationMs: () => complete.durationMs,
            status: complete.status,
          );
        } else if (updatedSteps.isNotEmpty) {
          final lastIdx = updatedSteps.length - 1;
          updatedSteps[lastIdx] = updatedSteps[lastIdx].copyWith(
            result: () => complete.result,
            durationMs: () => complete.durationMs,
            status: complete.status,
          );
        }
        emit(
          state.copyWith(
            activeTool: () => null,
            streamingToolSteps: updatedSteps,
          ),
        );
        break;
      case WorkflowResponse_Event.toolApprovalRequired:
        emit(
          state.copyWith(
            pendingApproval: () => event.response.toolApprovalRequired,
          ),
        );
        break;
      case WorkflowResponse_Event.finalResponse:
        emit(
          state.copyWith(
            streamingResponse: event.response.finalResponse.isNotEmpty
                ? event.response.finalResponse
                : state.streamingResponse,
          ),
        );
        break;
      case WorkflowResponse_Event.error:
        // The workflow is over: an approval it was waiting on can no longer be answered.
        emit(
          state.copyWith(
            error: () => event.response.error,
            isStreaming: false,
            activeTool: () => null,
            pendingApproval: () => null,
          ),
        );
        break;
      case WorkflowResponse_Event.notSet:
        break;
    }
  }

  void _onStreamErrorOccurred(
    StreamErrorOccurred event,
    Emitter<ChatState> emit,
  ) {
    if (!_isCurrentStream(event.sessionId)) return;
    _streamingSessionId = null;
    _workflowSubscription = null;
    // A stale approval banner would hide the input and send ApproveToolCall to a gate that no
    // longer exists.
    emit(
      state.copyWith(
        error: () => event.error.toString(),
        isStreaming: false,
        activeTool: () => null,
        pendingApproval: () => null,
      ),
    );
  }

  Future<void> _onStreamCompleted(
    StreamCompleted event,
    Emitter<ChatState> emit,
  ) async {
    if (!_isCurrentStream(event.sessionId)) return;
    final sessionId = event.sessionId ?? state.activeSession?.id;
    _streamingSessionId = null;
    _workflowSubscription = null;

    if (state.streamingResponse.isNotEmpty) {
      final agentMessage = Message(
        id: 'temp-agent-${DateTime.now().millisecondsSinceEpoch}',
        sessionId: state.activeSession?.id ?? '',
        sender: MessageSender.agent.value,
        content: state.streamingResponse,
      );
      emit(
        state.copyWith(
          messages: [...state.messages, agentMessage],
          isStreaming: false,
          streamingResponse: '',
          streamingToolSteps: const [],
          activeTool: () => null,
          pendingApproval: () => null,
        ),
      );
    } else {
      emit(
        state.copyWith(
          isStreaming: false,
          streamingToolSteps: const [],
          activeTool: () => null,
          pendingApproval: () => null,
        ),
      );
    }

    if (state.activeSession != null) {
      add(LoadSessionTelemetry(state.activeSession!.id));
    }

    // The local turn above only holds the final text: the tool_call/TOOL messages the daemon
    // persisted during the turn are what ChatTurn.fromMessages rebuilds the tool steps from, so
    // without them the steps card shown while streaming vanished. Reload the session's history,
    // unless the user selected another session meanwhile; on failure keep the local turn.
    if (sessionId == null || sessionId.isEmpty) return;
    final selectGeneration = _selectGeneration;
    final reloaded = await chatRepository.getSessionMessages(sessionId);
    if (selectGeneration != _selectGeneration ||
        state.activeSession?.id != sessionId ||
        _streamingSessionId != null) {
      return;
    }
    reloaded.when(
      onSuccess: (messages) => emit(state.copyWith(messages: messages)),
      onFailure: (_) {},
    );
  }

  void _onToggleSecondaryThoughtsVisibility(
    ToggleSecondaryThoughtsVisibility event,
    Emitter<ChatState> emit,
  ) {
    emit(
      state.copyWith(
        showSecondaryThoughts: event.show ?? !state.showSecondaryThoughts,
      ),
    );
  }

  void _onToggleSidebarCollapse(
    ToggleSidebarCollapse event,
    Emitter<ChatState> emit,
  ) {
    emit(state.copyWith(isSidebarCollapsed: !state.isSidebarCollapsed));
  }

  void _onSetSidebarCollapsed(
    SetSidebarCollapsed event,
    Emitter<ChatState> emit,
  ) {
    emit(state.copyWith(isSidebarCollapsed: event.isCollapsed));
  }

  Future<void> _onLoadSessionTelemetry(
    LoadSessionTelemetry event,
    Emitter<ChatState> emit,
  ) async {
    final generation = ++_telemetryGeneration;
    emit(state.copyWith(isLoadingTelemetry: true));
    final llmFuture = chatRepository.getLLMCalls(event.sessionId);
    final toolFuture = chatRepository.getToolCalls(event.sessionId);
    final llmResult = await llmFuture;
    final toolResult = await toolFuture;

    // A newer telemetry load (or session selection) superseded this one.
    if (generation != _telemetryGeneration) return;

    List<LLMCallTelemetry> llmCalls = state.llmCalls;
    List<ToolCallTelemetry> toolCalls = state.toolCalls;

    llmResult.when(onSuccess: (calls) => llmCalls = calls, onFailure: (_) {});

    toolResult.when(onSuccess: (calls) => toolCalls = calls, onFailure: (_) {});

    emit(
      state.copyWith(
        isLoadingTelemetry: false,
        llmCalls: llmCalls,
        toolCalls: toolCalls,
      ),
    );
  }

  Future<void> _onResolveToolApproval(
    ResolveToolApproval event,
    Emitter<ChatState> emit,
  ) async {
    emit(state.copyWith(pendingApproval: () => null));

    final result = await chatRepository.approveToolCall(
      approvalId: event.approvalId,
      approved: event.approved,
      markSafe: event.markSafe,
    );

    result.when(
      onSuccess: (_) {},
      onFailure: (exception) {
        emit(state.copyWith(error: () => exception.toString()));
      },
    );
  }

  /// True if [eventSessionId] belongs to the workflow currently being tracked. `null` opts out of
  /// the check (used when a stream event is dispatched directly, e.g. by a unit test exercising a
  /// handler in isolation, rather than through the real [_onSendMessage] wiring).
  bool _isCurrentStream(String? eventSessionId) =>
      eventSessionId == null || eventSessionId == _streamingSessionId;

  /// Cancels the in-flight workflow subscription, if any, and stops tracking it.
  ///
  /// The workflow keeps running and persisting to its session on the daemon regardless: this only
  /// stops the client from rendering or reacting to a generation it no longer follows. Once
  /// detached, [_isCurrentStream] rejects any frame still in the bloc's event queue for it.
  void _detachWorkflowStream() {
    _workflowSubscription?.cancel();
    _workflowSubscription = null;
    _streamingSessionId = null;
  }

  /// Detaches the in-flight workflow stream unless it already belongs to [keepSessionId], e.g.
  /// because the user reselected the very session that is streaming. Returns whether a stream was
  /// detached, so callers can reset the streaming UI fields that no longer apply.
  bool _detachWorkflowStreamUnless(String? keepSessionId) {
    if (_streamingSessionId == null || _streamingSessionId == keepSessionId) {
      return false;
    }
    _detachWorkflowStream();
    return true;
  }

  /// Returns [base] with every streaming-related field reset, when [abandoning] a stream that no
  /// longer belongs to the session about to be shown.
  ChatState _resetStreamingIfAbandoning(ChatState base, bool abandoning) {
    if (!abandoning) return base;
    return base.copyWith(
      isStreaming: false,
      streamingResponse: '',
      streamingToolSteps: const [],
      activeTool: () => null,
      pendingApproval: () => null,
    );
  }

  @override
  Future<void> close() {
    _detachWorkflowStream();
    return super.close();
  }
}
