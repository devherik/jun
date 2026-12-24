// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/src/features/chat/domain/prompt_repository.dart';
import 'package:jun_client/src/features/chat/domain/system_prompt.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_event.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_state.dart';

class MockPromptRepository extends Mock implements PromptRepository {}

void main() {
  late MockPromptRepository mockRepository;
  late PromptBloc promptBloc;

  final prompt1 = SystemPrompt(
    id: 'p1',
    title: 'Code Reviewer',
    content: 'Review code meticulously according to Clean Architecture.',
    createdAt: DateTime(2026, 1, 1),
  );

  setUpAll(() {
    registerFallbackValue(prompt1);
  });

  setUp(() {
    mockRepository = MockPromptRepository();
    promptBloc = PromptBloc(promptRepository: mockRepository);
  });

  tearDown(() {
    promptBloc.close();
  });

  group('PromptBloc Tests', () {
    test('initial state has empty prompts and not loading', () {
      expect(promptBloc.state.prompts, isEmpty);
      expect(promptBloc.state.isLoading, isFalse);
      expect(promptBloc.state.error, isNull);
    });

    blocTest<PromptBloc, PromptState>(
      'emits [isLoading=true, prompts=[prompt1]] on LoadPrompts success',
      build: () {
        when(() => mockRepository.loadPrompts())
            .thenAnswer((_) async => [prompt1]);
        return promptBloc;
      },
      act: (bloc) => bloc.add(const LoadPrompts()),
      expect: () => [
        const PromptState(isLoading: true),
        PromptState(isLoading: false, prompts: [prompt1]),
      ],
      verify: (_) {
        verify(() => mockRepository.loadPrompts()).called(1);
      },
    );

    blocTest<PromptBloc, PromptState>(
      'emits [isLoading=true, prompts=[prompt1]] on SavePrompt success',
      build: () {
        when(() => mockRepository.savePrompt(any())).thenAnswer((_) async {});
        when(() => mockRepository.loadPrompts())
            .thenAnswer((_) async => [prompt1]);
        return promptBloc;
      },
      act: (bloc) => bloc.add(SavePrompt(prompt1)),
      expect: () => [
        const PromptState(isLoading: true),
        PromptState(isLoading: false, prompts: [prompt1]),
      ],
      verify: (_) {
        verify(() => mockRepository.savePrompt(prompt1)).called(1);
        verify(() => mockRepository.loadPrompts()).called(1);
      },
    );

    blocTest<PromptBloc, PromptState>(
      'emits [isLoading=true, prompts=[]] on DeletePrompt success',
      build: () {
        when(() => mockRepository.deletePrompt(any())).thenAnswer((_) async {});
        when(() => mockRepository.loadPrompts()).thenAnswer((_) async => []);
        return promptBloc;
      },
      act: (bloc) => bloc.add(const DeletePrompt('p1')),
      expect: () => [
        const PromptState(isLoading: true),
        const PromptState(isLoading: false, prompts: []),
      ],
      verify: (_) {
        verify(() => mockRepository.deletePrompt('p1')).called(1);
        verify(() => mockRepository.loadPrompts()).called(1);
      },
    );
  });
}
