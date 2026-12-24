// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/core/sidecar/sidecar_bloc.dart';
import 'package:jun_client/src/core/sidecar/sidecar_event.dart';
import 'package:jun_client/src/core/sidecar/sidecar_state.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/left_sidebar.dart';
import 'package:mocktail/mocktail.dart';

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

class MockSidecarBloc extends MockBloc<SidecarEvent, SidecarState>
    implements SidecarBloc {}

void main() {
  late MockChatBloc mockChatBloc;
  late MockSidecarBloc mockSidecarBloc;

  final session1 = ChatSession(id: 'sess-1', title: 'Architecture Discussion');
  final session2 = ChatSession(id: 'sess-2', title: 'Debugging Go Routine');

  setUpAll(() {
    registerFallbackValue(const ToggleSidebarCollapse());
    registerFallbackValue(const SelectSession(''));
    registerFallbackValue(const CreateSession(title: ''));
  });

  setUp(() {
    mockChatBloc = MockChatBloc();
    mockSidecarBloc = MockSidecarBloc();

    when(() => mockSidecarBloc.state)
        .thenReturn(const SidecarConnected(port: 50051));
  });

  Widget createWidgetUnderTest({ChatState? state}) {
    when(() => mockChatBloc.state).thenReturn(
      state ??
          ChatState.initial().copyWith(
            sessions: [session1, session2],
            activeSession: () => session1,
            isSidebarCollapsed: false,
          ),
    );

    return MaterialApp(
      home: Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider<ChatBloc>.value(value: mockChatBloc),
            BlocProvider<SidecarBloc>.value(value: mockSidecarBloc),
          ],
          child: const LeftSidebar(),
        ),
      ),
    );
  }

  group('LeftSidebar Widget Tests', () {
    testWidgets('renders all subcomponents in expanded mode', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // 1. Header
      expect(find.text('Jun Harness'), findsOneWidget);
      expect(find.text('LLM Orchestration'), findsOneWidget);
      expect(find.text('⌘ K'), findsOneWidget);
      expect(find.byTooltip('Collapse sidebar (⌘ B)'), findsOneWidget);

      // 2. New conversation button
      expect(find.text('New Conversation'), findsOneWidget);

      // 3. Sessions list
      expect(find.text('Architecture Discussion'), findsOneWidget);
      expect(find.text('Debugging Go Routine'), findsOneWidget);
      expect(find.byTooltip('Delete session'), findsOneWidget);

      // 4. Sidecar status banner
      expect(find.text('Sidecar: 127.0.0.1:50051'), findsOneWidget);

      // 5. User profile footer
      expect(find.text('Jun Dev'), findsOneWidget);
      expect(find.text('jun.dev@example.com'), findsOneWidget);
      expect(find.byTooltip('Settings (⌘ ,)'), findsOneWidget);
    });

    testWidgets('clicking collapse button dispatches ToggleSidebarCollapse', (
      tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final collapseButton = find.byTooltip('Collapse sidebar (⌘ B)');
      expect(collapseButton, findsOneWidget);

      await tester.tap(collapseButton);
      await tester.pump();

      verify(() => mockChatBloc.add(const ToggleSidebarCollapse())).called(1);
    });

    testWidgets('renders compact subcomponents in collapsed rail mode', (
      tester,
    ) async {
      final collapsedState = ChatState.initial().copyWith(
        sessions: [session1, session2],
        activeSession: () => session1,
        isSidebarCollapsed: true,
      );

      await tester.pumpWidget(createWidgetUnderTest(state: collapsedState));
      await tester.pumpAndSettle();

      // Expanded labels should NOT be rendered
      expect(find.text('Jun Harness'), findsNothing);
      expect(find.text('New Conversation'), findsNothing);
      expect(find.text('Architecture Discussion'), findsNothing);
      expect(find.text('jun.dev@example.com'), findsNothing);

      // Compact controls should be rendered
      expect(find.byTooltip('Expand sidebar (⌘ B)'), findsOneWidget);
      expect(find.byTooltip('New Conversation'), findsOneWidget);
      expect(find.byTooltip('Architecture Discussion'), findsOneWidget);
      expect(find.byTooltip('Debugging Go Routine'), findsOneWidget);
      expect(find.byTooltip('Sidecar: 127.0.0.1:50051'), findsOneWidget);
    });

    testWidgets(
      'clicking expand button in rail mode dispatches ToggleSidebarCollapse',
      (tester) async {
        final collapsedState = ChatState.initial().copyWith(
          sessions: [session1, session2],
          activeSession: () => session1,
          isSidebarCollapsed: true,
        );

        await tester.pumpWidget(createWidgetUnderTest(state: collapsedState));
        await tester.pumpAndSettle();

        final expandButton = find.byTooltip('Expand sidebar (⌘ B)');
        expect(expandButton, findsOneWidget);

        await tester.tap(expandButton);
        await tester.pump();

        verify(() => mockChatBloc.add(const ToggleSidebarCollapse())).called(1);
      },
    );

    testWidgets('clicking a session item dispatches SelectSession', (
      tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final session2Tile = find.text('Debugging Go Routine');
      expect(session2Tile, findsOneWidget);

      await tester.tap(session2Tile);
      await tester.pump();

      verify(() => mockChatBloc.add(const SelectSession('sess-2'))).called(1);
    });

    testWidgets('clicking New Conversation button opens creation dialog', (
      tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final newConvBtn = find.text('New Conversation');
      await tester.tap(newConvBtn);
      await tester.pumpAndSettle();

      // Dialog should be open
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Enter session title...'), findsOneWidget);
      expect(find.text('Create'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });
  });
}
