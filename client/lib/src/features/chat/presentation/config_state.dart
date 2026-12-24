// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

import '../domain/entities/entities.dart';

@immutable
class ConfigState {
  final List<LLMProviderConfig> providers;
  final List<LLMModel> models;
  final List<MCPServer> mcpServers;
  final String? selectedModel;
  final bool isLoading;
  final bool isSaving;
  final String? error;
  final String? successMessage;
  final SecuritySettings? securitySettings;
  final List<SafeCommand> safeCommands;
  final bool isSecurityLoading;

  const ConfigState({
    this.providers = const [],
    this.models = const [],
    this.mcpServers = const [],
    this.selectedModel,
    this.isLoading = false,
    this.isSaving = false,
    this.error,
    this.successMessage,
    this.securitySettings,
    this.safeCommands = const [],
    this.isSecurityLoading = false,
  });

  factory ConfigState.initial() => const ConfigState();

  LLMProviderConfig? get activeProvider =>
      providers.where((p) => p.isActive).firstOrNull;

  bool isModelForProvider(LLMModel model, LLMProviderConfig provider) {
    if (provider.id.isNotEmpty && model.providerId == provider.id) {
      return true;
    }
    final pType = provider.provider.toUpperCase();
    if (model.providerId.toUpperCase() == pType) {
      return true;
    }
    if (model.providerId.toLowerCase() == 'provider-${pType.toLowerCase()}') {
      return true;
    }
    final modelNameLower = model.modelName.toLowerCase();
    if (pType == 'GEMINI' && modelNameLower.startsWith('gemini')) {
      return true;
    }
    if (pType == 'OLLAMA' &&
        (modelNameLower.startsWith('llama') ||
            modelNameLower.startsWith('mistral') ||
            modelNameLower.startsWith('qwen') ||
            modelNameLower.startsWith('deepseek') ||
            modelNameLower.startsWith('phi') ||
            modelNameLower.startsWith('gemma'))) {
      return true;
    }
    if (pType == 'OPENAI' && modelNameLower.startsWith('gpt')) {
      return true;
    }
    if (pType == 'ANTHROPIC' && modelNameLower.startsWith('claude')) {
      return true;
    }
    return false;
  }

  List<LLMModel> modelsForProvider(LLMProviderConfig provider) {
    return models.where((m) => isModelForProvider(m, provider)).toList();
  }

  List<LLMModel> get activeModels {
    final currentProvider = activeProvider;
    if (currentProvider == null) {
      return models.where((m) => m.isActive).toList();
    }
    return models
        .where((m) => m.isActive && isModelForProvider(m, currentProvider))
        .toList();
  }

  List<MCPServer> get activeMcpServers =>
      mcpServers.where((s) => s.isActive).toList();

  ConfigState copyWith({
    List<LLMProviderConfig>? providers,
    List<LLMModel>? models,
    List<MCPServer>? mcpServers,
    String? Function()? selectedModel,
    bool? isLoading,
    bool? isSaving,
    String? Function()? error,
    String? Function()? successMessage,
    SecuritySettings? Function()? securitySettings,
    List<SafeCommand>? safeCommands,
    bool? isSecurityLoading,
  }) {
    return ConfigState(
      providers: providers ?? this.providers,
      models: models ?? this.models,
      mcpServers: mcpServers ?? this.mcpServers,
      selectedModel: selectedModel != null
          ? selectedModel()
          : this.selectedModel,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: error != null ? error() : this.error,
      successMessage: successMessage != null
          ? successMessage()
          : this.successMessage,
      securitySettings: securitySettings != null
          ? securitySettings()
          : this.securitySettings,
      safeCommands: safeCommands ?? this.safeCommands,
      isSecurityLoading: isSecurityLoading ?? this.isSecurityLoading,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ConfigState &&
        listEquals(other.providers, providers) &&
        listEquals(other.models, models) &&
        listEquals(other.mcpServers, mcpServers) &&
        other.selectedModel == selectedModel &&
        other.isLoading == isLoading &&
        other.isSaving == isSaving &&
        other.error == error &&
        other.successMessage == successMessage &&
        other.securitySettings == securitySettings &&
        listEquals(other.safeCommands, safeCommands) &&
        other.isSecurityLoading == isSecurityLoading;
  }

  @override
  int get hashCode {
    return Object.hash(
      Object.hashAll(providers),
      Object.hashAll(models),
      Object.hashAll(mcpServers),
      selectedModel,
      isLoading,
      isSaving,
      error,
      successMessage,
      securitySettings,
      Object.hashAll(safeCommands),
      isSecurityLoading,
    );
  }
}
