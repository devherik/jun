// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/settings/telemetry_view.dart';
import 'package:mocktail/mocktail.dart';

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

void main() {
  late MockChatBloc mockChatBloc;

  setUpAll(() {
    registerFallbackValue(const LoadSessionTelemetry(''));
  });

  setUp(() {
    mockChatBloc = MockChatBloc();
  });

  Widget buildSubject(ChatState chatState) {
    when(() => mockChatBloc.state).thenReturn(chatState);
    return MaterialApp(
      home: Scaffold(
        body: BlocProvider<ChatBloc>.value(
          value: mockChatBloc,
          child: TelemetryView(chatState: chatState),
        ),
      ),
    );
  }

  group('TelemetryView Widget Tests', () {
    testWidgets(
      'renders all-session global view when no active session exists',
      (tester) async {
        final state = ChatState(
          sessions: [
            ChatSession(id: 'session-1', title: 'Session 1'),
            ChatSession(id: 'session-2', title: 'Session 2'),
          ],
          activeSession: null,
        );

        await tester.pumpWidget(buildSubject(state));
        await tester.pumpAndSettle();

        expect(find.text('Telemetry: All Sessions (Global)'), findsOneWidget);
        expect(find.text('Scope:'), findsOneWidget);
        expect(find.text('Period:'), findsOneWidget);
        expect(find.text('All Time'), findsOneWidget);
        expect(find.text('24 Hours'), findsOneWidget);
        expect(find.text('7 Days'), findsOneWidget);
        expect(find.text('30 Days'), findsOneWidget);

        verify(() => mockChatBloc.add(const LoadSessionTelemetry('')))
            .called(1);
      },
    );

    testWidgets('renders selected session view when active session exists', (
      tester,
    ) async {
      final active = ChatSession(id: 'session-1', title: 'Code Refactoring');
      final state = ChatState(sessions: [active], activeSession: active);

      await tester.pumpWidget(buildSubject(state));
      await tester.pumpAndSettle();

      expect(find.text('Telemetry: Code Refactoring'), findsOneWidget);
      verify(() => mockChatBloc.add(const LoadSessionTelemetry('session-1')))
          .called(1);
    });

    testWidgets('filters telemetry in-memory when switching period', (
      tester,
    ) async {
      final now = DateTime.now();
      final recentCall = LLMCallTelemetry(
        id: 'call-recent',
        sessionId: 'session-1',
        model: 'gemini-2.0-flash',
        promptTokens: 80,
        completionTokens: 20,
        totalTokens: 100,
        durationMs: 450,
        createdAt: now.subtract(const Duration(hours: 2)),
      );

      final oldCall = LLMCallTelemetry(
        id: 'call-old',
        sessionId: 'session-1',
        model: 'gemini-1.5-pro',
        promptTokens: 400,
        completionTokens: 100,
        totalTokens: 500,
        durationMs: 1200,
        createdAt: now.subtract(const Duration(days: 15)),
      );

      final state = ChatState(
        sessions: [ChatSession(id: 'session-1', title: 'Test Session')],
        activeSession: ChatSession(id: 'session-1', title: 'Test Session'),
        llmCalls: [recentCall, oldCall],
      );

      await tester.pumpWidget(buildSubject(state));
      await tester.pumpAndSettle();

      // On 'All Time', total tokens should be 600
      expect(find.text('600'), findsOneWidget);
      expect(find.text('2 records'), findsOneWidget);

      // Tap '24 Hours' filter chip
      await tester.tap(find.text('24 Hours'));
      await tester.pumpAndSettle();

      // Now only recentCall should match, total tokens = 100
      expect(find.text('100'), findsOneWidget);
      expect(find.text('1 records'), findsOneWidget);
      expect(find.text('gemini-2.0-flash'), findsOneWidget);
      expect(find.text('gemini-1.5-pro'), findsNothing);
    });

    testWidgets('refresh button triggers LoadSessionTelemetry', (tester) async {
      final active = ChatSession(id: 'session-99', title: 'Review');
      final state = ChatState(sessions: [active], activeSession: active);

      await tester.pumpWidget(buildSubject(state));
      await tester.pumpAndSettle();

      // Initial call
      verify(() => mockChatBloc.add(const LoadSessionTelemetry('session-99')))
          .called(1);

      // Tap refresh
      await tester.tap(find.byTooltip('Refresh Telemetry'));
      await tester.pumpAndSettle();

      verify(() => mockChatBloc.add(const LoadSessionTelemetry('session-99')))
          .called(1);
    });
  });
}
