// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/config_repository.dart';
import 'config_event.dart';
import 'config_state.dart';

/// BLoC handling LLM, MCP, and Security/Sandbox configuration changes.
class ConfigBloc extends Bloc<ConfigEvent, ConfigState> {
  final ConfigRepository configRepository;

  ConfigBloc({required this.configRepository}) : super(ConfigState.initial()) {
    on<LoadConfigs>(_onLoadConfigs);
    on<UpdateLLMProvider>(_onUpdateLLMProvider);
    on<SaveLLMModelEvent>(_onSaveLLMModel);
    on<DeleteLLMModelEvent>(_onDeleteLLMModel);
    on<ToggleLLMModelActiveEvent>(_onToggleLLMModelActive);
    on<SelectModelEvent>(_onSelectModel);
    on<ToggleMCPServer>(_onToggleMCPServer);
    on<AddMCPServer>(_onAddMCPServer);
    on<DeleteMCPServer>(_onDeleteMCPServer);
    on<TrustMCPServerEvent>(_onTrustMCPServer);
    on<LoadSecuritySettings>(_onLoadSecuritySettings);
    on<UpdateSecuritySettingsEvent>(_onUpdateSecuritySettings);
    on<AddSafeCommandEvent>(_onAddSafeCommand);
    on<DeleteSafeCommandEvent>(_onDeleteSafeCommand);
  }

  Future<void> _onLoadConfigs(
    LoadConfigs event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isLoading: true,
        error: () => null,
        successMessage: () => null,
      ),
    );

    final providersRes = await configRepository.listLLMProviders();
    final modelsRes = await configRepository.listLLMModels();
    final mcpServersRes = await configRepository.listMCPServers();

    providersRes.when(
      onSuccess: (providers) {
        modelsRes.when(
          onSuccess: (models) {
            mcpServersRes.when(
              onSuccess: (servers) {
                // Determine active models specifically for the active provider
                final activeProvider = providers
                    .where((p) => p.isActive)
                    .firstOrNull;
                final active = activeProvider != null
                    ? models
                          .where(
                            (m) =>
                                m.isActive &&
                                state.isModelForProvider(m, activeProvider),
                          )
                          .toList()
                    : models.where((m) => m.isActive).toList();

                String? selected = state.selectedModel;
                if (selected == null ||
                    !active.any((m) => m.modelName == selected)) {
                  selected = active.isNotEmpty ? active.first.modelName : null;
                }

                emit(
                  state.copyWith(
                    isLoading: false,
                    providers: providers,
                    models: models,
                    mcpServers: servers,
                    selectedModel: () => selected,
                  ),
                );
              },
              onFailure: (err) {
                emit(
                  state.copyWith(isLoading: false, error: () => err.toString()),
                );
              },
            );
          },
          onFailure: (err) {
            emit(state.copyWith(isLoading: false, error: () => err.toString()));
          },
        );
      },
      onFailure: (err) {
        emit(state.copyWith(isLoading: false, error: () => err.toString()));
      },
    );
  }

  Future<void> _onUpdateLLMProvider(
    UpdateLLMProvider event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );

    final saveRes = await configRepository.saveLLMProvider(event.provider);
    await saveRes.when(
      onSuccess: (_) async {
        emit(
          state.copyWith(
            isSaving: false,
            successMessage: () => 'LLM configuration updated successfully.',
          ),
        );
        add(const LoadConfigs());
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }

  Future<void> _onToggleMCPServer(
    ToggleMCPServer event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );

    final saveRes = await configRepository.saveMCPServer(event.server);
    await saveRes.when(
      onSuccess: (_) async {
        final syncRes = await configRepository.syncConfiguration();
        syncRes.when(
          onSuccess: (_) {
            emit(
              state.copyWith(
                isSaving: false,
                successMessage: () => 'MCP configuration updated successfully.',
              ),
            );
            add(const LoadConfigs());
          },
          onFailure: (err) {
            emit(state.copyWith(isSaving: false, error: () => err.toString()));
          },
        );
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }

  Future<void> _onAddMCPServer(
    AddMCPServer event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );

    final saveRes = await configRepository.saveMCPServer(event.server);
    await saveRes.when(
      onSuccess: (_) async {
        final syncRes = await configRepository.syncConfiguration();
        syncRes.when(
          onSuccess: (_) {
            emit(
              state.copyWith(
                isSaving: false,
                successMessage: () => 'MCP server added successfully.',
              ),
            );
            add(const LoadConfigs());
          },
          onFailure: (err) {
            emit(state.copyWith(isSaving: false, error: () => err.toString()));
          },
        );
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }

  Future<void> _onDeleteMCPServer(
    DeleteMCPServer event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );

    final deleteRes = await configRepository.deleteMCPServer(event.name);
    await deleteRes.when(
      onSuccess: (_) async {
        final syncRes = await configRepository.syncConfiguration();
        syncRes.when(
          onSuccess: (_) {
            emit(
              state.copyWith(
                isSaving: false,
                successMessage: () => 'MCP server deleted successfully.',
              ),
            );
            add(const LoadConfigs());
          },
          onFailure: (err) {
            emit(state.copyWith(isSaving: false, error: () => err.toString()));
          },
        );
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }

  Future<void> _onTrustMCPServer(
    TrustMCPServerEvent event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );

    final res = await configRepository.trustMCPServer(
      name: event.name,
      trustStatus: event.trustStatus,
    );

    await res.when(
      onSuccess: (_) async {
        final syncRes = await configRepository.syncConfiguration();
        syncRes.when(
          onSuccess: (_) {
            emit(
              state.copyWith(
                isSaving: false,
                successMessage: () =>
                    'MCP server trust status updated successfully.',
              ),
            );
            add(const LoadConfigs());
          },
          onFailure: (err) {
            emit(state.copyWith(isSaving: false, error: () => err.toString()));
          },
        );
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }

  Future<void> _onSaveLLMModel(
    SaveLLMModelEvent event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );

    final res = await configRepository.saveLLMModel(event.model);
    res.when(
      onSuccess: (_) {
        emit(
          state.copyWith(
            isSaving: false,
            successMessage: () => 'Model saved successfully.',
          ),
        );
        add(const LoadConfigs());
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }

  Future<void> _onDeleteLLMModel(
    DeleteLLMModelEvent event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );

    final res = await configRepository.deleteLLMModel(event.id);
    res.when(
      onSuccess: (_) {
        emit(
          state.copyWith(
            isSaving: false,
            successMessage: () => 'Model removed successfully.',
          ),
        );
        add(const LoadConfigs());
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }

  Future<void> _onToggleLLMModelActive(
    ToggleLLMModelActiveEvent event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );

    final res = await configRepository.setLLMModelActive(
      id: event.id,
      isActive: event.isActive,
    );
    res.when(
      onSuccess: (_) {
        emit(
          state.copyWith(
            isSaving: false,
            successMessage: () => 'Model status updated successfully.',
          ),
        );
        add(const LoadConfigs());
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }

  void _onSelectModel(SelectModelEvent event, Emitter<ConfigState> emit) {
    emit(state.copyWith(selectedModel: () => event.modelName));
  }

  Future<void> _onLoadSecuritySettings(
    LoadSecuritySettings event,
    Emitter<ConfigState> emit,
  ) async {
    emit(state.copyWith(isSecurityLoading: true, error: () => null));
    final secRes = await configRepository.getSecuritySettings();
    final safeRes = await configRepository.listSafeCommands();

    secRes.when(
      onSuccess: (settings) {
        safeRes.when(
          onSuccess: (commands) {
            emit(
              state.copyWith(
                isSecurityLoading: false,
                securitySettings: () => settings,
                safeCommands: commands,
              ),
            );
          },
          onFailure: (err) {
            emit(
              state.copyWith(
                isSecurityLoading: false,
                securitySettings: () => settings,
                error: () => err.toString(),
              ),
            );
          },
        );
      },
      onFailure: (err) {
        emit(
          state.copyWith(isSecurityLoading: false, error: () => err.toString()),
        );
      },
    );
  }

  Future<void> _onUpdateSecuritySettings(
    UpdateSecuritySettingsEvent event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );
    final res = await configRepository.updateSecuritySettings(event.settings);
    res.when(
      onSuccess: (settings) {
        emit(
          state.copyWith(
            isSaving: false,
            securitySettings: () => settings,
            successMessage: () => 'Security & Sandbox settings saved.',
          ),
        );
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }

  Future<void> _onAddSafeCommand(
    AddSafeCommandEvent event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );
    final res = await configRepository.addSafeCommand(event.pattern);
    res.when(
      onSuccess: (cmd) {
        emit(
          state.copyWith(
            isSaving: false,
            safeCommands: [...state.safeCommands, cmd],
            successMessage: () => 'Safe command pattern added.',
          ),
        );
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }

  Future<void> _onDeleteSafeCommand(
    DeleteSafeCommandEvent event,
    Emitter<ConfigState> emit,
  ) async {
    emit(
      state.copyWith(
        isSaving: true,
        error: () => null,
        successMessage: () => null,
      ),
    );
    final res = await configRepository.deleteSafeCommand(event.id);
    res.when(
      onSuccess: (_) {
        emit(
          state.copyWith(
            isSaving: false,
            safeCommands: state.safeCommands
                .where((c) => c.id != event.id)
                .toList(),
            successMessage: () => 'Safe command pattern removed.',
          ),
        );
      },
      onFailure: (err) {
        emit(state.copyWith(isSaving: false, error: () => err.toString()));
      },
    );
  }
}
