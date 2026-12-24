// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/src/features/chat/domain/system_prompt.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_event.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_state.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/settings/system_prompts_tab.dart';

class MockPromptBloc extends MockBloc<PromptEvent, PromptState>
    implements PromptBloc {}

void main() {
  late MockPromptBloc mockPromptBloc;

  final prompt1 = SystemPrompt(
    id: 'p1',
    title: 'Code Reviewer',
    content: 'Review code meticulously.',
    createdAt: DateTime(2026, 1, 1),
  );

  setUpAll(() {
    registerFallbackValue(const LoadPrompts());
    registerFallbackValue(SavePrompt(prompt1));
    registerFallbackValue(const DeletePrompt(''));
  });

  setUp(() {
    mockPromptBloc = MockPromptBloc();
  });

  Widget createWidgetUnderTest(PromptState state) {
    when(() => mockPromptBloc.state).thenReturn(state);

    return MaterialApp(
      home: Scaffold(
        body: BlocProvider<PromptBloc>.value(
          value: mockPromptBloc,
          child: const SystemPromptsTab(),
        ),
      ),
    );
  }

  group('SystemPromptsTab Widget Tests', () {
    testWidgets(
      'renders empty state when no prompts defined (clean starting state)',
      (tester) async {
        await tester.pumpWidget(
          createWidgetUnderTest(const PromptState(prompts: [])),
        );

        expect(find.text('No System Prompts Defined'), findsOneWidget);
        expect(find.text('Create Prompt'), findsOneWidget);
      },
    );

    testWidgets('renders list of prompts when present', (tester) async {
      await tester.pumpWidget(
        createWidgetUnderTest(PromptState(prompts: [prompt1])),
      );

      expect(find.text('Code Reviewer'), findsOneWidget);
      expect(find.text('Review code meticulously.'), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    });

    testWidgets('creating prompt from dialog dispatches SavePrompt', (
      tester,
    ) async {
      await tester.pumpWidget(
        createWidgetUnderTest(const PromptState(prompts: [])),
      );

      // Tap 'New Prompt' button in header
      await tester.tap(find.widgetWithText(ElevatedButton, 'New Prompt'));
      await tester.pumpAndSettle();

      expect(find.text('New System Prompt'), findsOneWidget);

      // Enter title and content
      await tester.enterText(
        find.widgetWithText(TextField, 'Prompt Title'),
        'Architect',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'System Instructions'),
        'System Architecture guidelines.',
      );
      await tester.pump();

      // Tap Create
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create'));
      await tester.pumpAndSettle();

      verify(
        () => mockPromptBloc.add(
          any(
            that: isA<SavePrompt>()
                .having((e) => e.prompt.title, 'title', 'Architect')
                .having(
                  (e) => e.prompt.content,
                  'content',
                  'System Architecture guidelines.',
                ),
          ),
        ),
      ).called(1);
    });

    testWidgets(
      'deleting prompt opens confirmation and dispatches DeletePrompt',
      (tester) async {
        await tester.pumpWidget(
          createWidgetUnderTest(PromptState(prompts: [prompt1])),
        );

        await tester.tap(find.byIcon(Icons.delete_outline));
        await tester.pumpAndSettle();

        expect(find.text('Delete Prompt'), findsOneWidget);
        expect(
          find.text('Are you sure you want to delete "Code Reviewer"?'),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
        await tester.pumpAndSettle();

        verify(() => mockPromptBloc.add(const DeletePrompt('p1'))).called(1);
      },
    );
  });
}
