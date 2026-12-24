// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import '../../../../src/core/utils/result.dart';
import 'entities/entities.dart';

/// Repository interface managing LLM Provider and MCP Server configurations.
abstract interface class ConfigRepository {
  /// Lists all registered LLM Provider configurations.
  Future<Result<List<LLMProviderConfig>, Exception>> listLLMProviders();

  /// Saves or updates an LLM Provider configuration.
  Future<Result<void, Exception>> saveLLMProvider(LLMProviderConfig provider);

  /// Deletes a specific LLM Provider configuration.
  Future<Result<void, Exception>> deleteLLMProvider(String id);

  /// Lists registered LLM Models.
  Future<Result<List<LLMModel>, Exception>> listLLMModels({
    String? providerId,
    bool activeOnly = false,
  });

  /// Saves or updates an LLM Model configuration.
  Future<Result<void, Exception>> saveLLMModel(LLMModel model);

  /// Deletes a specific LLM Model configuration.
  Future<Result<void, Exception>> deleteLLMModel(String id);

  /// Toggles active status of an LLM Model.
  Future<Result<void, Exception>> setLLMModelActive({
    required String id,
    required bool isActive,
  });

  /// Lists all registered MCP Server configurations.
  Future<Result<List<MCPServer>, Exception>> listMCPServers();

  /// Saves or updates an MCP Server configuration.
  Future<Result<void, Exception>> saveMCPServer(MCPServer server);

  /// Deletes a specific MCP Server configuration by name.
  Future<Result<void, Exception>> deleteMCPServer(String name);

  /// Triggers a configuration sync on the sidecar daemon.
  Future<Result<void, Exception>> syncConfiguration();

  /// Updates the security trust status of an MCP server.
  Future<Result<void, Exception>> trustMCPServer({
    required String name,
    required String trustStatus,
  });

  /// Retrieves global security & sandbox settings.
  Future<Result<SecuritySettings, Exception>> getSecuritySettings();

  /// Updates global security & sandbox settings.
  Future<Result<SecuritySettings, Exception>> updateSecuritySettings(
    SecuritySettings settings,
  );

  /// Lists all registered safe command patterns.
  Future<Result<List<SafeCommand>, Exception>> listSafeCommands();

  /// Adds a pattern to the safe commands list.
  Future<Result<SafeCommand, Exception>> addSafeCommand(String pattern);

  /// Deletes a safe command pattern by ID.
  Future<Result<void, Exception>> deleteSafeCommand(String id);
}
