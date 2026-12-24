// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/domain/attachment_file.dart';
import 'package:jun_client/src/features/chat/domain/attachment_guardrail.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/domain/file_processor.dart';
import 'package:jun_client/src/features/chat/presentation/attachment_cubit.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/features/chat/presentation/rag_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/rag_event.dart';
import 'package:jun_client/src/features/chat/presentation/rag_state.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/workspace/chat_input_bar.dart';
import 'package:mocktail/mocktail.dart';

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

class MockConfigBloc extends MockBloc<ConfigEvent, ConfigState>
    implements ConfigBloc {}

class MockRAGBloc extends MockBloc<RAGEvent, RAGState> implements RAGBloc {}

class MockFileProcessor extends Mock implements AttachmentFileProcessor {}

void main() {
  late MockChatBloc mockChatBloc;
  late MockConfigBloc mockConfigBloc;
  late MockRAGBloc mockRagBloc;
  late MockFileProcessor fileProcessor;
  late AttachmentCubit attachmentCubit;

  setUpAll(() {
    registerFallbackValue(SendMessage(content: 'test', agent: Agent()));
    registerFallbackValue(const IndexDocumentEvent(name: '', content: ''));
  });

  setUp(() {
    mockChatBloc = MockChatBloc();
    mockConfigBloc = MockConfigBloc();
    when(() => mockChatBloc.state).thenReturn(ChatState.initial());
    when(() => mockConfigBloc.state)
        .thenReturn(const ConfigState(selectedModel: 'gemini-2.0-flash'));
    mockRagBloc = MockRAGBloc();
    when(() => mockRagBloc.state).thenReturn(const RAGInitial());
    fileProcessor = MockFileProcessor();
    attachmentCubit = AttachmentCubit(fileProcessor: fileProcessor);
  });

  tearDown(() => attachmentCubit.close());

  Widget createWidgetUnderTest({bool isStreaming = false}) {
    return MaterialApp(
      home: Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider<ChatBloc>.value(value: mockChatBloc),
            BlocProvider<ConfigBloc>.value(value: mockConfigBloc),
            BlocProvider<RAGBloc>.value(value: mockRagBloc),
            BlocProvider<AttachmentCubit>.value(value: attachmentCubit),
          ],
          child: ChatInputBar(isStreaming: isStreaming),
        ),
      ),
    );
  }

  group('ChatInputBar Widget Tests', () {
    testWidgets('pressing Enter submits the message', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest());

      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);

      await tester.enterText(textFieldFinder, 'Hello world');
      await tester.pump();

      // Press Enter
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      verify(
        () => mockChatBloc.add(
          any(
            that: isA<SendMessage>().having(
              (e) => e.content,
              'content',
              'Hello world',
            ),
          ),
        ),
      ).called(1);
    });

    testWidgets('pressing Ctrl+Enter inserts a newline without submitting', (
      tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());

      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);

      await tester.enterText(textFieldFinder, 'Line 1');
      await tester.pump();

      // Press Ctrl + Enter
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();

      // Verify SendMessage was NOT dispatched
      verifyNever(() => mockChatBloc.add(any(that: isA<SendMessage>())));

      // Verify text now has newline
      final TextField textField = tester.widget(textFieldFinder);
      expect(textField.controller?.text, contains('\n'));
    });

    testWidgets('input is blocked when no model is selected', (tester) async {
      when(() => mockConfigBloc.state)
          .thenReturn(const ConfigState(selectedModel: null));

      await tester.pumpWidget(createWidgetUnderTest());

      // Should render placeholder warning
      expect(
        find.text('Select an active model to start chatting...'),
        findsOneWidget,
      );

      final textFieldFinder = find.byType(TextField);
      final TextField textField = tester.widget(textFieldFinder);
      expect(textField.enabled, isFalse);

      // Verify SendMessage is never called
      verifyNever(() => mockChatBloc.add(any(that: isA<SendMessage>())));
    });

    testWidgets(
      'sends pending attachments composed by AttachmentCubit and indexes RAG ones',
      (tester) async {
        const report = AttachedFile(
          id: 'r',
          fileName: 'report.md',
          originalPath: '/tmp/report.md',
          fileType: AttachmentFileType.markdown,
          sizeBytes: 6,
          processedContent: '# Q3\n',
        );
        when(
          () => fileProcessor.processFile(
            '/tmp/report.md',
            addToRag: any(named: 'addToRag'),
          ),
        ).thenAnswer((_) async => report);

        await tester.pumpWidget(createWidgetUnderTest());
        await attachmentCubit.addFiles(const [
          PickedAttachment(name: 'report.md', path: '/tmp/report.md'),
        ]);
        await tester.pump();
        expect(find.text('report.md'), findsOneWidget); // shown in the tray

        await tester.tap(find.byType(TextField));
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();

        verify(
          () => mockRagBloc.add(
            const IndexDocumentEvent(name: 'report.md', content: '# Q3\n'),
          ),
        ).called(1);
        final sent =
            verify(() => mockChatBloc.add(captureAny())).captured.single
                as SendMessage;
        expect(
          sent.content,
          startsWith('Please analyze the attached document.\n\n'),
        );
        expect(sent.modelOverride, 'gemini-2.0-flash');
        expect(attachmentCubit.state.attachments, isEmpty);
      },
    );

    testWidgets('shows a guardrail alert for rejected attachments', (
      tester,
    ) async {
      when(
        () => fileProcessor.processFile(
          '/tmp/evil.md',
          addToRag: any(named: 'addToRag'),
        ),
      ).thenThrow(
        const AttachmentGuardrailException(
          fileName: 'evil.md',
          violationType: GuardrailViolationType.promptInjection,
          reason: 'Prompt injection detected',
        ),
      );

      await tester.pumpWidget(createWidgetUnderTest());
      await attachmentCubit.addFiles(const [
        PickedAttachment(name: 'evil.md', path: '/tmp/evil.md'),
      ]);
      await tester.pump();

      expect(
        find.text(
          'Attachment Guardrail Alert:\nevil.md: Prompt injection detected',
        ),
        findsOneWidget,
      );
    });
  });
}
