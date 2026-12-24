// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/src/features/chat/domain/system_prompt.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_event.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_state.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/left_sidebar/dialogs/new_conversation_dialog.dart';

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

class MockPromptBloc extends MockBloc<PromptEvent, PromptState>
    implements PromptBloc {}

void main() {
  late MockChatBloc mockChatBloc;
  late MockPromptBloc mockPromptBloc;

  final prompt1 = SystemPrompt(
    id: 'p1',
    title: 'Senior Architect',
    content: 'Enforce Clean Architecture and SOLID strictly.',
    createdAt: DateTime(2026, 1, 1),
  );

  setUpAll(() {
    registerFallbackValue(const LoadPrompts());
    registerFallbackValue(const CreateSession(title: ''));
  });

  setUp(() {
    mockChatBloc = MockChatBloc();
    mockPromptBloc = MockPromptBloc();
    when(() => mockChatBloc.state).thenReturn(ChatState.initial());
  });

  Widget createWidgetUnderTest(PromptState promptState) {
    when(() => mockPromptBloc.state).thenReturn(promptState);

    return MaterialApp(
      home: Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider<ChatBloc>.value(value: mockChatBloc),
            BlocProvider<PromptBloc>.value(value: mockPromptBloc),
          ],
          child: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showNewConversationDialog(context),
              child: const Text('Open Dialog'),
            ),
          ),
        ),
      ),
    );
  }

  group('NewConversationDialog Widget Tests', () {
    testWidgets(
      'creates session with empty system prompt override by default',
      (tester) async {
        await tester.pumpWidget(
          createWidgetUnderTest(const PromptState(prompts: [])),
        );

        await tester.tap(find.text('Open Dialog'));
        await tester.pumpAndSettle();

        expect(find.text('New Conversation'), findsWidgets);
        expect(find.text('None (Default Assistant)'), findsOneWidget);

        final titleFinder = find.byType(TextField);
        await tester.enterText(titleFinder, 'Clean Architecture Chat');
        await tester.pump();

        await tester.tap(find.widgetWithText(ElevatedButton, 'Create'));
        await tester.pumpAndSettle();

        verify(
          () => mockChatBloc.add(
            const CreateSession(
              title: 'Clean Architecture Chat',
              systemPromptOverride: '',
            ),
          ),
        ).called(1);
      },
    );

    testWidgets('creates session with selected system prompt override', (
      tester,
    ) async {
      await tester.pumpWidget(
        createWidgetUnderTest(PromptState(prompts: [prompt1])),
      );

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      // Open Dropdown
      await tester.tap(find.text('None (Default Assistant)'));
      await tester.pumpAndSettle();

      // Select 'Senior Architect'
      await tester.tap(find.text('Senior Architect').last);
      await tester.pumpAndSettle();

      // Verify preview is displayed
      expect(
        find.text('Enforce Clean Architecture and SOLID strictly.'),
        findsOneWidget,
      );

      final titleFinder = find.byType(TextField);
      await tester.enterText(titleFinder, 'Review Project Jun');
      await tester.pump();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Create'));
      await tester.pumpAndSettle();

      verify(
        () => mockChatBloc.add(
          CreateSession(
            title: 'Review Project Jun',
            systemPromptOverride:
                'Enforce Clean Architecture and SOLID strictly.',
          ),
        ),
      ).called(1);
    });
  });
}
