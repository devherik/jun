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
  group('ConfigBloc Tests', () {
    late MockConfigRepository mockRepository;
    late ConfigBloc configBloc;

    final dummyProviders = [
      LLMProviderConfig(
        id: 'p1',
        provider: 'GEMINI',
        apiKey: 'key-123',
        isActive: true,
      ),
    ];
    final dummyModels = [
      LLMModel(
        id: 'm1',
        providerId: 'p1',
        modelName: 'gemini-2.0-flash',
        displayName: 'Gemini 2.0 Flash',
        isActive: true,
      ),
    ];
    final dummyMcpServers = [
      MCPServer(
        name: 'filesystem',
        transport: 'STDIO',
        executionPath: 'npx',
        isActive: false,
      ),
    ];

    setUpAll(() {
      registerFallbackValue(LLMProviderConfig());
      registerFallbackValue(LLMModel());
      registerFallbackValue(MCPServer());
      registerFallbackValue(SecuritySettings());
      registerFallbackValue(SafeCommand());
    });

    setUp(() {
      mockRepository = MockConfigRepository();
      configBloc = ConfigBloc(configRepository: mockRepository);

      // Default stubs to prevent unawaited Null type errors
      when(() => mockRepository.listLLMProviders())
          .thenAnswer((_) async => Success(dummyProviders));
      when(() => mockRepository.listLLMModels())
          .thenAnswer((_) async => Success(dummyModels));
      when(() => mockRepository.listMCPServers())
          .thenAnswer((_) async => Success(dummyMcpServers));
      when(() => mockRepository.getSecuritySettings()).thenAnswer(
        (_) async => Success(SecuritySettings(sandboxMode: 'SANDBOXED')),
      );
      when(() => mockRepository.listSafeCommands())
          .thenAnswer((_) async => const Success([]));
    });

    tearDown(() {
      configBloc.close();
    });

    test('initial state is ConfigState.initial()', () {
      expect(configBloc.state, equals(ConfigState.initial()));
    });

    blocTest<ConfigBloc, ConfigState>(
      'emits correct states when LoadConfigs is successful',
      build: () => configBloc,
      act: (bloc) => bloc.add(const LoadConfigs()),
      expect: () => [
        const ConfigState(isLoading: true),
        ConfigState(
          isLoading: false,
          providers: dummyProviders,
          models: dummyModels,
          selectedModel: 'gemini-2.0-flash',
          mcpServers: dummyMcpServers,
        ),
      ],
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits error state when LoadConfigs fails',
      build: () {
        when(() => mockRepository.listLLMProviders())
            .thenAnswer((_) async => Failure(Exception('gRPC Error')));
        return configBloc;
      },
      act: (bloc) => bloc.add(const LoadConfigs()),
      expect: () => [
        const ConfigState(isLoading: true),
        const ConfigState(isLoading: false, error: 'Exception: gRPC Error'),
      ],
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits saving state and saves/syncs LLM provider configuration successfully',
      build: () {
        when(() => mockRepository.saveLLMProvider(any()))
            .thenAnswer((_) async => const Success(null));
        return configBloc;
      },
      act: (bloc) => bloc.add(UpdateLLMProvider(dummyProviders.first)),
      expect: () => [
        const ConfigState(isSaving: true),
        const ConfigState(
          isSaving: false,
          successMessage: 'LLM configuration updated successfully.',
        ),
        // Because add(LoadConfigs()) is called at the end:
        const ConfigState(
          isLoading: true,
          isSaving: false,
          successMessage: null,
        ),
        ConfigState(
          isLoading: false,
          isSaving: false,
          successMessage: null,
          providers: dummyProviders,
          models: dummyModels,
          selectedModel: 'gemini-2.0-flash',
          mcpServers: dummyMcpServers,
        ),
      ],
      verify: (_) {
        verify(() => mockRepository.saveLLMProvider(any())).called(1);
      },
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits saving state and saves LLM model successfully',
      build: () {
        when(() => mockRepository.saveLLMModel(any()))
            .thenAnswer((_) async => const Success(null));
        return configBloc;
      },
      act: (bloc) => bloc.add(SaveLLMModelEvent(dummyModels.first)),
      expect: () => [
        const ConfigState(isSaving: true),
        const ConfigState(
          isSaving: false,
          successMessage: 'Model saved successfully.',
        ),
        const ConfigState(
          isLoading: true,
          isSaving: false,
          successMessage: null,
        ),
        ConfigState(
          isLoading: false,
          isSaving: false,
          successMessage: null,
          providers: dummyProviders,
          models: dummyModels,
          selectedModel: 'gemini-2.0-flash',
          mcpServers: dummyMcpServers,
        ),
      ],
      verify: (_) {
        verify(() => mockRepository.saveLLMModel(any())).called(1);
      },
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits saving state and toggles LLM model active status successfully',
      build: () {
        when(
          () => mockRepository.setLLMModelActive(
            id: any(named: 'id'),
            isActive: any(named: 'isActive'),
          ),
        ).thenAnswer((_) async => const Success(null));
        return configBloc;
      },
      act: (bloc) =>
          bloc.add(const ToggleLLMModelActiveEvent(id: 'm1', isActive: false)),
      expect: () => [
        const ConfigState(isSaving: true),
        const ConfigState(
          isSaving: false,
          successMessage: 'Model status updated successfully.',
        ),
        const ConfigState(
          isLoading: true,
          isSaving: false,
          successMessage: null,
        ),
        ConfigState(
          isLoading: false,
          isSaving: false,
          successMessage: null,
          providers: dummyProviders,
          models: dummyModels,
          selectedModel: 'gemini-2.0-flash',
          mcpServers: dummyMcpServers,
        ),
      ],
      verify: (_) {
        verify(
          () => mockRepository.setLLMModelActive(id: 'm1', isActive: false),
        ).called(1);
      },
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits saving state and deletes LLM model successfully',
      build: () {
        when(() => mockRepository.deleteLLMModel(any()))
            .thenAnswer((_) async => const Success(null));
        return configBloc;
      },
      act: (bloc) => bloc.add(const DeleteLLMModelEvent('m1')),
      expect: () => [
        const ConfigState(isSaving: true),
        const ConfigState(
          isSaving: false,
          successMessage: 'Model removed successfully.',
        ),
        const ConfigState(
          isLoading: true,
          isSaving: false,
          successMessage: null,
        ),
        ConfigState(
          isLoading: false,
          isSaving: false,
          successMessage: null,
          providers: dummyProviders,
          models: dummyModels,
          selectedModel: 'gemini-2.0-flash',
          mcpServers: dummyMcpServers,
        ),
      ],
      verify: (_) {
        verify(() => mockRepository.deleteLLMModel('m1')).called(1);
      },
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits updated selectedModel on SelectModelEvent',
      build: () => configBloc,
      act: (bloc) => bloc.add(const SelectModelEvent('custom-model-id')),
      expect: () => [const ConfigState(selectedModel: 'custom-model-id')],
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits saving state and toggles MCP server successfully',
      build: () {
        when(() => mockRepository.saveMCPServer(any()))
            .thenAnswer((_) async => const Success(null));
        when(() => mockRepository.syncConfiguration())
            .thenAnswer((_) async => const Success(null));
        return configBloc;
      },
      act: (bloc) => bloc.add(ToggleMCPServer(dummyMcpServers.first)),
      expect: () => [
        const ConfigState(isSaving: true),
        const ConfigState(
          isSaving: false,
          successMessage: 'MCP configuration updated successfully.',
        ),
        // Because add(LoadConfigs()) is called at the end:
        const ConfigState(
          isLoading: true,
          isSaving: false,
          successMessage: null,
        ),
        ConfigState(
          isLoading: false,
          isSaving: false,
          successMessage: null,
          providers: dummyProviders,
          models: dummyModels,
          selectedModel: 'gemini-2.0-flash',
          mcpServers: dummyMcpServers,
        ),
      ],
      verify: (_) {
        verify(() => mockRepository.saveMCPServer(any())).called(1);
        verify(() => mockRepository.syncConfiguration()).called(1);
      },
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits saving state and updates MCP server trust status successfully',
      build: () {
        when(
          () => mockRepository.trustMCPServer(
            name: any(named: 'name'),
            trustStatus: any(named: 'trustStatus'),
          ),
        ).thenAnswer((_) async => const Success(null));
        when(() => mockRepository.syncConfiguration())
            .thenAnswer((_) async => const Success(null));
        return configBloc;
      },
      act: (bloc) => bloc.add(
        const TrustMCPServerEvent(name: 'filesystem', trustStatus: 'TRUSTED'),
      ),
      expect: () => [
        const ConfigState(isSaving: true),
        const ConfigState(
          isSaving: false,
          successMessage: 'MCP server trust status updated successfully.',
        ),
        const ConfigState(
          isLoading: true,
          isSaving: false,
          successMessage: null,
        ),
        ConfigState(
          isLoading: false,
          isSaving: false,
          successMessage: null,
          providers: dummyProviders,
          models: dummyModels,
          selectedModel: 'gemini-2.0-flash',
          mcpServers: dummyMcpServers,
        ),
      ],
      verify: (_) {
        verify(
          () => mockRepository.trustMCPServer(
            name: 'filesystem',
            trustStatus: 'TRUSTED',
          ),
        ).called(1);
        verify(() => mockRepository.syncConfiguration()).called(1);
      },
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits correct states when LoadSecuritySettings is successful',
      build: () {
        when(() => mockRepository.getSecuritySettings()).thenAnswer(
          (_) async => Success(
            SecuritySettings(
              sandboxMode: 'SANDBOXED',
              sandboxPath: '/tmp/workspace',
              allowFileTools: true,
              allowTerminalTool: true,
              requireTerminalHitl: true,
            ),
          ),
        );
        when(() => mockRepository.listSafeCommands()).thenAnswer(
          (_) async => Success([SafeCommand(id: 'c1', pattern: 'git status')]),
        );
        return configBloc;
      },
      act: (bloc) => bloc.add(const LoadSecuritySettings()),
      expect: () => [
        const ConfigState(isSecurityLoading: true),
        ConfigState(
          isSecurityLoading: false,
          securitySettings: SecuritySettings(
            sandboxMode: 'SANDBOXED',
            sandboxPath: '/tmp/workspace',
            allowFileTools: true,
            allowTerminalTool: true,
            requireTerminalHitl: true,
          ),
          safeCommands: [SafeCommand(id: 'c1', pattern: 'git status')],
        ),
      ],
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits saving and updated security settings on UpdateSecuritySettingsEvent',
      build: () {
        final updated = SecuritySettings(
          sandboxMode: 'FREE',
          allowFileTools: true,
          allowTerminalTool: false,
        );
        when(() => mockRepository.updateSecuritySettings(any()))
            .thenAnswer((_) async => Success(updated));
        return configBloc;
      },
      act: (bloc) => bloc.add(
        UpdateSecuritySettingsEvent(
          SecuritySettings(
            sandboxMode: 'FREE',
            allowFileTools: true,
            allowTerminalTool: false,
          ),
        ),
      ),
      expect: () => [
        const ConfigState(isSaving: true),
        ConfigState(
          isSaving: false,
          securitySettings: SecuritySettings(
            sandboxMode: 'FREE',
            allowFileTools: true,
            allowTerminalTool: false,
          ),
          successMessage: 'Security & Sandbox settings saved.',
        ),
      ],
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits saving and updated safe commands on AddSafeCommandEvent',
      build: () {
        when(() => mockRepository.addSafeCommand('npm test')).thenAnswer(
          (_) async => Success(SafeCommand(id: 'c2', pattern: 'npm test')),
        );
        return configBloc;
      },
      act: (bloc) => bloc.add(const AddSafeCommandEvent('npm test')),
      expect: () => [
        const ConfigState(isSaving: true),
        ConfigState(
          isSaving: false,
          safeCommands: [SafeCommand(id: 'c2', pattern: 'npm test')],
          successMessage: 'Safe command pattern added.',
        ),
      ],
    );

    blocTest<ConfigBloc, ConfigState>(
      'emits saving and filtered safe commands on DeleteSafeCommandEvent',
      seed: () => ConfigState(
        safeCommands: [
          SafeCommand(id: 'c1', pattern: 'git status'),
          SafeCommand(id: 'c2', pattern: 'npm test'),
        ],
      ),
      build: () {
        when(() => mockRepository.deleteSafeCommand('c1'))
            .thenAnswer((_) async => const Success(null));
        return configBloc;
      },
      act: (bloc) => bloc.add(const DeleteSafeCommandEvent('c1')),
      expect: () => [
        ConfigState(
          isSaving: true,
          safeCommands: [
            SafeCommand(id: 'c1', pattern: 'git status'),
            SafeCommand(id: 'c2', pattern: 'npm test'),
          ],
        ),
        ConfigState(
          isSaving: false,
          safeCommands: [SafeCommand(id: 'c2', pattern: 'npm test')],
          successMessage: 'Safe command pattern removed.',
        ),
      ],
    );
  });
}
