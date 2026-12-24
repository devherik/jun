// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/core/sidecar/sidecar_bloc.dart';
import 'package:jun_client/src/core/sidecar/sidecar_event.dart';
import 'package:jun_client/src/core/sidecar/sidecar_state.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/domain/file_processor.dart';
import 'package:jun_client/src/features/chat/presentation/attachment_cubit.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';
import 'package:jun_client/src/features/chat/presentation/chat_view.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/center_workspace.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/left_sidebar.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/workspace/chat_input_bar.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/workspace/tool_approval_banner.dart';
import 'package:mocktail/mocktail.dart';

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

class MockSidecarBloc extends MockBloc<SidecarEvent, SidecarState>
    implements SidecarBloc {}

class MockConfigBloc extends MockBloc<ConfigEvent, ConfigState>
    implements ConfigBloc {}

class MockFileProcessor extends Mock implements AttachmentFileProcessor {}

void main() {
  late MockChatBloc mockChatBloc;
  late MockSidecarBloc mockSidecarBloc;
  late MockConfigBloc mockConfigBloc;

  final dummySession = ChatSession(id: 'session-1', title: 'Test Session');

  setUpAll(() {
    registerFallbackValue(const ToggleSidebarCollapse());
    registerFallbackValue(const SelectSession(''));
    registerFallbackValue(const SelectModelEvent(''));
  });

  setUp(() {
    mockChatBloc = MockChatBloc();
    mockSidecarBloc = MockSidecarBloc();
    mockConfigBloc = MockConfigBloc();

    when(() => mockChatBloc.state).thenReturn(
      ChatState.initial().copyWith(
        sessions: [dummySession],
        activeSession: () => dummySession,
        isSidebarCollapsed: false,
      ),
    );

    when(() => mockSidecarBloc.state)
        .thenReturn(const SidecarConnected(port: 50051));

    when(() => mockConfigBloc.state)
        .thenReturn(const ConfigState(selectedModel: 'gemini-2.0-flash'));
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider<ChatBloc>.value(value: mockChatBloc),
          BlocProvider<SidecarBloc>.value(value: mockSidecarBloc),
          BlocProvider<ConfigBloc>.value(value: mockConfigBloc),
          BlocProvider<AttachmentCubit>(
            create: (_) => AttachmentCubit(fileProcessor: MockFileProcessor()),
          ),
        ],
        child: const ChatView(),
      ),
    );
  }

  group('error snackbar (C-B12)', () {
    testWidgets(
      'an error is shown once, not again on unrelated state changes',
      (tester) async {
        tester.view.physicalSize = const Size(1600, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final idle = ChatState.initial().copyWith(
          sessions: [dummySession],
          activeSession: () => dummySession,
        );
        final states = StreamController<ChatState>();
        addTearDown(states.close);
        whenListen(mockChatBloc, states.stream, initialState: idle);
        await tester.pumpWidget(createWidgetUnderTest());

        final failed = idle.copyWith(error: () => 'Failed to load sessions');
        when(() => mockChatBloc.state).thenReturn(failed);
        states.add(failed);
        await tester.pump();
        expect(find.text('Failed to load sessions'), findsOneWidget);

        // The error stays in the state while the user, e.g., toggles the sidebar (Ctrl+B).
        final toggled = failed.copyWith(isSidebarCollapsed: true);
        when(() => mockChatBloc.state).thenReturn(toggled);
        states.add(toggled);
        await tester.pump();

        // Let the first snackbar run out (its 4 s timer starts once the entrance animation ends):
        // a second, identical one used to be queued behind it.
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('Failed to load sessions'), findsNothing);
      },
    );
  });

  group('tool approval banner (C-B7)', () {
    testWidgets(
      'appears above the input without discarding the draft being typed',
      (tester) async {
        tester.view.physicalSize = const Size(1600, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final idle = ChatState.initial().copyWith(
          sessions: [dummySession],
          activeSession: () => dummySession,
        );
        final states = StreamController<ChatState>();
        addTearDown(states.close);
        whenListen(mockChatBloc, states.stream, initialState: idle);

        await tester.pumpWidget(createWidgetUnderTest());
        final input = find.descendant(
          of: find.byType(ChatInputBar),
          matching: find.byType(TextField),
        );
        await tester.enterText(input, 'my unsent draft');

        // The agent asks for approval mid-stream: the banner used to *replace* the input bar,
        // disposing its State and with it the draft and any pending attachments.
        final awaitingApproval = idle.copyWith(
          isStreaming: true,
          pendingApproval: () => ToolApprovalRequiredEvent(
            approvalId: 'app-1',
            mcpServerName: 'terminal',
            toolName: 'run_terminal_command',
            arguments: '{"command":"ls"}',
          ),
        );
        when(() => mockChatBloc.state).thenReturn(awaitingApproval);
        states.add(awaitingApproval);
        await tester.pump();

        expect(find.byType(ToolApprovalBanner), findsOneWidget);
        expect(find.byType(ChatInputBar), findsOneWidget);
        expect(
          tester.widget<TextField>(input).controller!.text,
          'my unsent draft',
        );

        when(() => mockChatBloc.state).thenReturn(idle);
        states.add(idle);
        await tester.pump();

        expect(find.byType(ToolApprovalBanner), findsNothing);
        expect(
          tester.widget<TextField>(input).controller!.text,
          'my unsent draft',
        );
      },
    );
  });

  group('ChatView Layout Tests', () {
    testWidgets('renders LeftSidebar and CenterWorkspace components', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createWidgetUnderTest());

      expect(find.byType(LeftSidebar), findsOneWidget);
      expect(find.byType(CenterWorkspace), findsOneWidget);
    });

    testWidgets(
      'constrains CenterWorkspace to 70% width and centers it on larger screens (>= 1000px available)',
      (tester) async {
        // Set a wide screen surface size: 1600x900
        tester.view.physicalSize = const Size(1600, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(createWidgetUnderTest());

        final workspaceFinder = find.byType(CenterWorkspace);
        expect(workspaceFinder, findsOneWidget);

        // Sidebar is 280px + divider 1px = 281px.
        // Available width in Expanded = 1600 - 281 = 1319px (>= 1000px).
        // Target container width = 1319 * 0.7 = 923.3px.
        // CenterWorkspace is inside Container with 1px border on each side (2px total).
        final workspaceSize = tester.getSize(workspaceFinder);
        expect(workspaceSize.width, closeTo(1319 * 0.7 - 2.0, 0.1));
      },
    );

    testWidgets(
      'uses 100% available width for CenterWorkspace on compact screens (< 1000px available)',
      (tester) async {
        // Set a compact screen surface size: 1100x700
        // Available width in Expanded = 1100 - 281 = 819px (< 1000px).
        tester.view.physicalSize = const Size(1100, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(createWidgetUnderTest());

        final workspaceFinder = find.byType(CenterWorkspace);
        expect(workspaceFinder, findsOneWidget);

        // Sidebar is 280px + divider 1px = 281px.
        // Available width in Expanded = 1100 - 281 = 819px (< 1000px).
        // Target width should be 100% of available space = 819px (no vertical borders).
        final workspaceSize = tester.getSize(workspaceFinder);
        expect(workspaceSize.width, closeTo(819, 0.1));
      },
    );
  });
}
