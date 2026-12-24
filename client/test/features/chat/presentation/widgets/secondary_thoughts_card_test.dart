// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/domain/tool_execution_step.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/secondary_thoughts_card.dart';

void main() {
  group('SecondaryThoughtsCard Widget Tests', () {
    final sampleSteps = [
      ToolExecutionStep(
        id: '1',
        toolName: 'rag_search',
        arguments: '{"query":"clean architecture"}',
        result: '{"results": ["doc1", "doc2"]}',
        durationMs: 85,
        status: ToolExecutionStatus.success,
      ),
      ToolExecutionStep(
        id: '2',
        toolName: 'read_file',
        arguments: '{"path":"/etc/hosts"}',
        result: '127.0.0.1 localhost',
        durationMs: 15,
        status: ToolExecutionStatus.success,
      ),
    ];

    testWidgets(
      'renders collapsed summary bar by default with tool count and duration',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SecondaryThoughtsCard(
                toolSteps: sampleSteps,
                initiallyExpanded: false,
              ),
            ),
          ),
        );

        expect(
          find.text('Secondary Thoughts & Tool Invocations'),
          findsOneWidget,
        );
        expect(find.text('2 tools'), findsOneWidget);
        expect(find.text('• 100ms'), findsOneWidget);
        // Detailed steps should not be visible when collapsed
        expect(find.text('Arguments'), findsNothing);
      },
    );

    testWidgets(
      'expands to show tool details, arguments, and raw results on tap',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SecondaryThoughtsCard(
                toolSteps: sampleSteps,
                initiallyExpanded: false,
              ),
            ),
          ),
        );

        // Tap to expand
        await tester.tap(find.text('Secondary Thoughts & Tool Invocations'));
        await tester.pumpAndSettle();

        // Tool names
        expect(find.text('rag_search'), findsOneWidget);
        expect(find.text('read_file'), findsOneWidget);

        // Status and Latency badges
        expect(find.text('Success'), findsNWidgets(2));
        expect(find.text('85ms'), findsOneWidget);
        expect(find.text('15ms'), findsOneWidget);

        // Headers for Arguments and Raw Output
        expect(find.text('Arguments'), findsNWidgets(2));
        expect(find.text('Raw Output / Return Data'), findsNWidgets(2));
      },
    );

    testWidgets('renders running indicator when a tool is executing', (
      tester,
    ) async {
      final runningSteps = [
        ToolExecutionStep(
          id: '1',
          toolName: 'bash_exec',
          arguments: '{"command":"docker ps"}',
          status: ToolExecutionStatus.executing,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SecondaryThoughtsCard(
              toolSteps: runningSteps,
              isStreaming: true,
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(find.text('Running'), findsOneWidget);
      expect(find.text('bash_exec'), findsOneWidget);
    });
  });
}
