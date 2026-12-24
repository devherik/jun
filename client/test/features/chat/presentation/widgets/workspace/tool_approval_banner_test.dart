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
import 'package:jun_client/src/features/chat/presentation/widgets/workspace/tool_approval_banner.dart';
import 'package:mocktail/mocktail.dart';

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

void main() {
  late MockChatBloc mockChatBloc;

  setUpAll(() {
    registerFallbackValue(
      const ResolveToolApproval(approvalId: 'fallback', approved: false),
    );
  });

  setUp(() {
    mockChatBloc = MockChatBloc();
    when(() => mockChatBloc.state).thenReturn(ChatState.initial());
  });

  final testApproval = ToolApprovalRequiredEvent(
    approvalId: 'app-999',
    toolName: 'delete_file',
    mcpServerName: 'filesystem',
    arguments: '{"path": "/tmp/test.txt"}',
  );

  Widget createWidgetUnderTest() {
    return MaterialApp(
      home: Scaffold(
        body: BlocProvider<ChatBloc>.value(
          value: mockChatBloc,
          child: ToolApprovalBanner(approval: testApproval),
        ),
      ),
    );
  }

  group('ToolApprovalBanner Widget Tests', () {
    testWidgets('renders tool approval details and JSON args', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest());

      expect(find.text('Tool Call Approval Required'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains('delete_file') &&
              widget.text.toPlainText().contains('filesystem'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('/tmp/test.txt'), findsOneWidget);
      expect(find.text('Approve & Resume'), findsOneWidget);
      expect(find.text('Deny / Abort'), findsOneWidget);
    });

    testWidgets(
      'tapping Approve & Resume adds ResolveToolApproval with approved true',
      (tester) async {
        await tester.pumpWidget(createWidgetUnderTest());

        await tester.tap(find.text('Approve & Resume'));
        await tester.pump();

        verify(
          () => mockChatBloc.add(
            const ResolveToolApproval(approvalId: 'app-999', approved: true),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'tapping Deny / Abort adds ResolveToolApproval with approved false',
      (tester) async {
        await tester.pumpWidget(createWidgetUnderTest());

        await tester.tap(find.text('Deny / Abort'));
        await tester.pump();

        verify(
          () => mockChatBloc.add(
            const ResolveToolApproval(approvalId: 'app-999', approved: false),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'renders terminal command banner with Approve Once and Approve & Mark Safe',
      (tester) async {
        final terminalApproval = ToolApprovalRequiredEvent(
          approvalId: 'term-123',
          toolName: 'run_terminal_command',
          mcpServerName: 'standard',
          arguments: '{"command": "echo hello"}',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BlocProvider<ChatBloc>.value(
                value: mockChatBloc,
                child: ToolApprovalBanner(approval: terminalApproval),
              ),
            ),
          ),
        );

        expect(find.text('Terminal Command Approval Required'), findsOneWidget);
        expect(find.text('echo hello'), findsOneWidget);
        expect(find.text('Approve Once'), findsOneWidget);
        expect(find.text('Approve & Mark Safe'), findsOneWidget);

        // Tap Approve Once
        await tester.tap(find.text('Approve Once'));
        await tester.pump();
        verify(
          () => mockChatBloc.add(
            const ResolveToolApproval(
              approvalId: 'term-123',
              approved: true,
              markSafe: false,
            ),
          ),
        ).called(1);

        // Tap Approve & Mark Safe
        await tester.tap(find.text('Approve & Mark Safe'));
        await tester.pump();
        verify(
          () => mockChatBloc.add(
            const ResolveToolApproval(
              approvalId: 'term-123',
              approved: true,
              markSafe: true,
            ),
          ),
        ).called(1);
      },
    );
  });
}
