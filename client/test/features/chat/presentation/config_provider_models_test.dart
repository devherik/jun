// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/src/core/utils/result.dart';
import 'package:jun_client/src/features/chat/domain/config_repository.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';

class MockConfigRepository extends Mock implements ConfigRepository {}

void main() {
  group('ConfigState and ConfigBloc Provider Scoping Tests', () {
    final geminiProvider = LLMProviderConfig(
      id: 'prov-gemini-uuid',
      provider: 'GEMINI',
      apiKey: 'gemini-key',
      isActive: true,
    );

    final ollamaProvider = LLMProviderConfig(
      id: 'prov-ollama-uuid',
      provider: 'OLLAMA',
      apiKey: '',
      baseUrl: 'http://localhost:11434',
      isActive: false,
    );

    final geminiModel = LLMModel(
      id: 'model-gemini-1',
      providerId: 'prov-gemini-uuid',
      modelName: 'gemini-2.0-flash',
      displayName: 'Gemini 2.0 Flash',
      isActive: true,
    );

    final ollamaModel = LLMModel(
      id: 'model-ollama-1',
      providerId: 'prov-ollama-uuid',
      modelName: 'llama3.1',
      displayName: 'Llama 3.1 8B',
      isActive: true,
    );

    test('activeModels only returns models belonging to active provider', () {
      final state = ConfigState(
        providers: [geminiProvider, ollamaProvider],
        models: [geminiModel, ollamaModel],
      );

      expect(state.activeProvider, equals(geminiProvider));
      expect(state.activeModels, hasLength(1));
      expect(state.activeModels.first.modelName, equals('gemini-2.0-flash'));
    });

    test('modelsForProvider scopes models to given provider correctly', () {
      final state = ConfigState(
        providers: [geminiProvider, ollamaProvider],
        models: [geminiModel, ollamaModel],
      );

      final geminiModels = state.modelsForProvider(geminiProvider);
      expect(geminiModels, hasLength(1));
      expect(geminiModels.first.modelName, equals('gemini-2.0-flash'));

      final ollamaModels = state.modelsForProvider(ollamaProvider);
      expect(ollamaModels, hasLength(1));
      expect(ollamaModels.first.modelName, equals('llama3.1'));
    });

    test('modelsForProvider handles provider slug and prefix fallbacks', () {
      final orphanedGeminiModel = LLMModel(
        id: 'orphan-1',
        providerId: 'provider-gemini',
        modelName: 'gemini-1.5-pro',
        displayName: 'Gemini 1.5 Pro',
        isActive: true,
      );

      final state = ConfigState(
        providers: [geminiProvider],
        models: [orphanedGeminiModel],
      );

      final models = state.modelsForProvider(geminiProvider);
      expect(models, hasLength(1));
      expect(models.first.modelName, equals('gemini-1.5-pro'));
    });

    blocTest<ConfigBloc, ConfigState>(
      'switching active provider updates selectedModel to new provider model',
      build: () {
        final mockRepo = MockConfigRepository();
        final activeOllama = LLMProviderConfig(
          id: 'prov-ollama-uuid',
          provider: 'OLLAMA',
          isActive: true,
        );
        final inactiveGemini = LLMProviderConfig(
          id: 'prov-gemini-uuid',
          provider: 'GEMINI',
          isActive: false,
        );

        when(() => mockRepo.listLLMProviders())
            .thenAnswer((_) async => Success([inactiveGemini, activeOllama]));
        when(() => mockRepo.listLLMModels())
            .thenAnswer((_) async => Success([geminiModel, ollamaModel]));
        when(() => mockRepo.listMCPServers())
            .thenAnswer((_) async => const Success([]));

        // Initial state had gemini selected
        return ConfigBloc(configRepository: mockRepo)..emit(
          ConfigState(
            providers: [geminiProvider, ollamaProvider],
            models: [geminiModel, ollamaModel],
            selectedModel: 'gemini-2.0-flash',
          ),
        );
      },
      act: (bloc) => bloc.add(const LoadConfigs()),
      expect: () => [
        isA<ConfigState>().having((s) => s.isLoading, 'isLoading', true),
        isA<ConfigState>()
            .having((s) => s.isLoading, 'isLoading', false)
            .having((s) => s.selectedModel, 'selectedModel', 'llama3.1')
            .having(
              (s) => s.activeModels.map((m) => m.modelName),
              'activeModels',
              ['llama3.1'],
            ),
      ],
    );
  });
}
