// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/workspace/workspace_empty_state.dart';

void main() {
  group('WorkspaceEmptyState Widget Tests (River of Thoughts)', () {
    testWidgets('renders serene greeting and peaceful subtext', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: WorkspaceEmptyState())),
      );

      expect(find.text('Where shall our thoughts flow today?'), findsOneWidget);
      expect(
        find.text(
          'A quiet space to write, reflect, and explore with AI companions.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders primary action pebble button and invokes callback', (
      tester,
    ) async {
      bool startTriggered = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WorkspaceEmptyState(
              onNewConversation: () {
                startTriggered = true;
              },
            ),
          ),
        ),
      );

      final buttonFinder = find.widgetWithText(InkWell, 'Begin a Conversation');
      expect(buttonFinder, findsOneWidget);

      await tester.tap(buttonFinder);
      await tester.pump();

      expect(startTriggered, isTrue);
    });

    testWidgets('renders starter thought pebble prompts', (tester) async {
      String? selectedPrompt;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WorkspaceEmptyState(
              onSelectPrompt: (prompt) {
                selectedPrompt = prompt;
              },
            ),
          ),
        ),
      );

      expect(find.text('Draft a thoughtful reflection'), findsOneWidget);
      expect(find.text('Plan a calm, unhurried journey'), findsOneWidget);
      expect(find.text('Distill notes into key takeaways'), findsOneWidget);

      await tester.tap(find.text('Draft a thoughtful reflection'));
      await tester.pump();

      expect(selectedPrompt, 'Draft a thoughtful reflection');
    });
  });
}
