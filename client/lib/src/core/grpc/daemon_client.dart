// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'generated/daemon.pbgrpc.dart';

/// Abstract contract for interacting with the Go sidecar Daemon.
///
/// This provides complete separation between UI/domain logic and the concrete
/// gRPC infrastructure, allowing easy mocking in tests.
abstract interface class DaemonClient {
  /// Creates a new chat session.
  Future<CreateSessionResponse> createSession({
    required String title,
    String systemPromptOverride = '',
  });

  /// Retrieves details of a specific chat session.
  Future<GetSessionResponse> getSession(String id);

  /// Lists all active chat sessions.
  Future<ListSessionsResponse> listSessions();

  /// Deletes a specific chat session.
  Future<void> deleteSession(String id);

  /// Renames an existing chat session title.
  Future<void> updateSessionTitle({required String id, required String title});

  /// Retrieves the message history for a specific chat session.
  Future<GetSessionMessagesResponse> getSessionMessages(String sessionId);

  /// Saves or updates an LLM Provider Configuration (BYOK).
  Future<void> saveLLMProvider(LLMProviderConfig provider);

  /// Lists all registered LLM Provider Configurations.
  Future<ListLLMProvidersResponse> listLLMProviders();

  /// Deletes a specific LLM Provider Configuration.
  Future<void> deleteLLMProvider(String id);

  /// Saves or updates an LLM Model configuration.
  Future<void> saveLLMModel(LLMModel model);

  /// Lists registered LLM Models.
  Future<ListLLMModelsResponse> listLLMModels({
    String? providerId,
    bool activeOnly = false,
  });

  /// Deletes a specific LLM Model configuration.
  Future<void> deleteLLMModel(String id);

  /// Toggles active status of an LLM Model.
  Future<void> setLLMModelActive({required String id, required bool isActive});

  /// Saves or updates an MCP Server Configuration.
  Future<void> saveMCPServer(MCPServer server);

  /// Lists all registered MCP Server Configurations.
  Future<ListMCPServersResponse> listMCPServers();

  /// Deletes a specific MCP Server Configuration.
  Future<void> deleteMCPServer(String name);

  /// Retrieves LLM call logs and telemetry for a specific session.
  Future<GetLLMCallsResponse> getLLMCalls(String sessionId);

  /// Retrieves tool execution logs and telemetry for a specific session.
  Future<GetToolCallsResponse> getToolCalls(String sessionId);

  /// Synchronizes configuration settings with the sidecar daemon.
  Future<void> syncConfiguration();

  /// Executes an agent workflow and returns a real-time stream of tokens
  /// and tool execution event snapshots.
  Stream<WorkflowResponse> executeWorkflow({
    required String sessionId,
    required Agent agent,
    String? modelOverride,
    String? userPrompt,
  });

  /// Indexes document raw content.
  Future<void> indexDocument({
    required String documentName,
    required String content,
  });

  /// Searches indexed documents using FTS5 lexical BM25 matching.
  Future<SearchDocumentsResponse> searchDocuments({
    required String query,
    int maxResults = 10,
  });

  /// Clears all indexed document chunks.
  Future<void> clearDocuments();

  /// Lists summary metadata of all currently indexed documents in RAG memory.
  Future<ListDocumentsResponse> listDocuments();

  /// Deletes a specific document and purges its RAG FTS5 index.
  Future<void> deleteDocument(String documentName);

  /// Resolves a pending tool approval decision.
  Future<void> approveToolCall({
    required String approvalId,
    required bool approved,
    bool markSafe = false,
  });

  /// Updates the security trust status of an MCP server.
  Future<void> trustMCPServer({
    required String name,
    required String trustStatus,
  });

  /// Retrieves global security & sandbox settings.
  Future<SecuritySettings> getSecuritySettings();

  /// Updates global security & sandbox settings.
  Future<SecuritySettings> updateSecuritySettings(SecuritySettings settings);

  /// Lists all registered safe commands that bypass HITL.
  Future<ListSafeCommandsResponse> listSafeCommands();

  /// Adds a pattern to the safe commands list.
  Future<SafeCommand> addSafeCommand(String pattern);

  /// Deletes a safe command pattern by ID.
  Future<void> deleteSafeCommand(String id);

  /// Gracefully closes the underlying gRPC client channel.
  Future<void> shutdown();
}
