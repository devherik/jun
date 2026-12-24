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
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/workspace/chat_header.dart';
import 'package:mocktail/mocktail.dart';

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

class MockConfigBloc extends MockBloc<ConfigEvent, ConfigState>
    implements ConfigBloc {}

void main() {
  late MockChatBloc mockChatBloc;
  late MockConfigBloc mockConfigBloc;

  setUpAll(() {
    registerFallbackValue(const SelectModelEvent(''));
  });

  final dummySession = ChatSession(id: 'session-1', title: 'Test Session');

  setUp(() {
    mockChatBloc = MockChatBloc();
    mockConfigBloc = MockConfigBloc();
    when(() => mockChatBloc.state).thenReturn(
      ChatState.initial().copyWith(activeSession: () => dummySession),
    );
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      home: Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider<ChatBloc>.value(value: mockChatBloc),
            BlocProvider<ConfigBloc>.value(value: mockConfigBloc),
          ],
          child: ChatHeader(
            activeSession: dummySession,
            totalTokens: 0,
            totalLLMDurationMs: 0,
          ),
        ),
      ),
    );
  }

  group('ChatHeader Widget Tests', () {
    testWidgets('displays "No active models" when activeModels is empty', (
      tester,
    ) async {
      when(() => mockConfigBloc.state)
          .thenReturn(const ConfigState(providers: [], models: []));

      await tester.pumpWidget(createWidgetUnderTest());

      expect(find.text('No active models'), findsOneWidget);
    });

    testWidgets(
      'displays dropdown with active provider models and triggers SelectModelEvent on change',
      (tester) async {
        final geminiProvider = LLMProviderConfig(
          id: 'prov-gemini',
          provider: 'GEMINI',
          isActive: true,
        );
        final model1 = LLMModel(
          id: 'm1',
          providerId: 'prov-gemini',
          modelName: 'gemini-2.0-flash',
          displayName: 'Gemini 2.0 Flash',
          isActive: true,
        );
        final model2 = LLMModel(
          id: 'm2',
          providerId: 'prov-gemini',
          modelName: 'gemini-1.5-pro',
          displayName: 'Gemini 1.5 Pro',
          isActive: true,
        );

        when(() => mockConfigBloc.state).thenReturn(
          ConfigState(
            providers: [geminiProvider],
            models: [model1, model2],
            selectedModel: 'gemini-2.0-flash',
          ),
        );

        await tester.pumpWidget(createWidgetUnderTest());

        expect(find.text('Gemini 2.0 Flash'), findsOneWidget);
        expect(find.byType(DropdownButton<String>), findsOneWidget);

        // Tap dropdown to open options
        await tester.tap(find.byType(DropdownButton<String>));
        await tester.pumpAndSettle();

        // Tap second model
        await tester.tap(find.text('Gemini 1.5 Pro').last);
        await tester.pumpAndSettle();

        verify(
          () => mockConfigBloc.add(
            any(
              that: isA<SelectModelEvent>().having(
                (e) => e.modelName,
                'modelName',
                'gemini-1.5-pro',
              ),
            ),
          ),
        ).called(1);
      },
    );
  });
}
