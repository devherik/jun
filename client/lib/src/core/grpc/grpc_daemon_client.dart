// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:grpc/grpc.dart';

import '../config/app_config.dart';
import 'daemon_auth_token.dart';
import 'daemon_client.dart';
import 'generated/daemon.pbgrpc.dart';

/// Concrete implementation of [DaemonClient] utilizing the `grpc` package.
///
/// Manages the [ClientChannel] lifecycle and encapsulates gRPC service calls
/// to the Go sidecar daemon.
class GrpcDaemonClient implements DaemonClient {
  final ClientChannel _channel;
  final DaemonServiceClient _client;

  /// Standard constructor for production usage.
  ///
  /// Connects to the Go daemon at the address in [config] (by default 127.0.0.1:50051).
  /// Configures appropriate timeout, credentials, and keepalive options.
  GrpcDaemonClient({
    AppConfig config = const AppConfig(devMode: false),
    ChannelOptions? options,
  }) : this.test(
         channel: ClientChannel(
           config.host,
           port: config.port,
           options:
               options ??
               const ChannelOptions(
                 credentials: ChannelCredentials.insecure(),
                 // Keep connection alive with a 30s heartbeat interval
                 keepAlive: ClientKeepAliveOptions(
                   pingInterval: Duration(seconds: 30),
                   timeout: Duration(seconds: 10),
                   permitWithoutCalls: true,
                 ),
               ),
         ),
       );

  /// Test and internal constructor supporting channel injection.
  ///
  /// Unless a [serviceClient] is injected, every call carries the daemon's bearer
  /// token read through [authToken].
  GrpcDaemonClient.test({
    required ClientChannel channel,
    DaemonServiceClient? serviceClient,
    DaemonAuthToken? authToken,
  }) : _channel = channel,
       _client =
           serviceClient ??
           DaemonServiceClient(
             channel,
             options: CallOptions(
               providers: [(authToken ?? DaemonAuthToken()).attach],
             ),
           );

  @visibleForTesting
  Object get channelHost => _channel.host;

  @visibleForTesting
  int get channelPort => _channel.port;

  /// Default timeout deadline applied to unary daemon RPCs to prevent permanent UI lockups.
  static const Duration defaultUnaryTimeout = Duration(seconds: 15);

  /// Long timeout deadline applied to heavy batch/indexing daemon RPCs.
  static const Duration longUnaryTimeout = Duration(seconds: 30);

  CallOptions _unaryOptions([Duration timeout = defaultUnaryTimeout]) {
    return CallOptions(timeout: timeout);
  }

  @override
  Future<CreateSessionResponse> createSession({
    required String title,
    String systemPromptOverride = '',
  }) async {
    final request = CreateSessionRequest(
      title: title,
      systemPromptOverride: systemPromptOverride,
    );
    try {
      return await _client.createSession(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<GetSessionResponse> getSession(String id) async {
    final request = GetSessionRequest(id: id);
    try {
      return await _client.getSession(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<ListSessionsResponse> listSessions() async {
    try {
      return await _client.listSessions(Empty(), options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> deleteSession(String id) async {
    final request = DeleteSessionRequest(id: id);
    try {
      await _client.deleteSession(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> updateSessionTitle({
    required String id,
    required String title,
  }) async {
    final request = UpdateSessionTitleRequest(sessionId: id, title: title);
    try {
      await _client.updateSessionTitle(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<GetSessionMessagesResponse> getSessionMessages(
    String sessionId,
  ) async {
    final request = GetSessionMessagesRequest(sessionId: sessionId);
    try {
      return await _client.getSessionMessages(
        request,
        options: _unaryOptions(),
      );
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> saveLLMProvider(LLMProviderConfig provider) async {
    final request = SaveLLMProviderRequest(provider: provider);
    try {
      await _client.saveLLMProvider(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<ListLLMProvidersResponse> listLLMProviders() async {
    try {
      return await _client.listLLMProviders(Empty(), options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> deleteLLMProvider(String id) async {
    final request = DeleteLLMProviderRequest(id: id);
    try {
      await _client.deleteLLMProvider(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> saveLLMModel(LLMModel model) async {
    final request = SaveLLMModelRequest(model: model);
    try {
      await _client.saveLLMModel(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<ListLLMModelsResponse> listLLMModels({
    String? providerId,
    bool activeOnly = false,
  }) async {
    final request = ListLLMModelsRequest(
      providerId: providerId,
      activeOnly: activeOnly,
    );
    try {
      return await _client.listLLMModels(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> deleteLLMModel(String id) async {
    final request = DeleteLLMModelRequest(id: id);
    try {
      await _client.deleteLLMModel(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> setLLMModelActive({
    required String id,
    required bool isActive,
  }) async {
    final request = SetLLMModelActiveRequest(id: id, isActive: isActive);
    try {
      await _client.setLLMModelActive(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> saveMCPServer(MCPServer server) async {
    final request = SaveMCPServerRequest(server: server);
    try {
      await _client.saveMCPServer(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<ListMCPServersResponse> listMCPServers() async {
    try {
      return await _client.listMCPServers(Empty(), options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> deleteMCPServer(String name) async {
    final request = DeleteMCPServerRequest(name: name);
    try {
      await _client.deleteMCPServer(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<GetLLMCallsResponse> getLLMCalls(String sessionId) async {
    final request = GetLLMCallsRequest(sessionId: sessionId);
    try {
      return await _client.getLLMCalls(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<GetToolCallsResponse> getToolCalls(String sessionId) async {
    final request = GetToolCallsRequest(sessionId: sessionId);
    try {
      return await _client.getToolCalls(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> syncConfiguration() async {
    try {
      await _client.syncConfiguration(
        Empty(),
        options: _unaryOptions(longUnaryTimeout),
      );
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Stream<WorkflowResponse> executeWorkflow({
    required String sessionId,
    required Agent agent,
    String? modelOverride,
    String? userPrompt,
  }) {
    final request = WorkflowRequest(
      sessionId: sessionId,
      agent: agent,
      modelOverride: modelOverride,
      userPrompt: userPrompt,
    );
    try {
      return _client.executeWorkflow(request);
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> indexDocument({
    required String documentName,
    required String content,
  }) async {
    final request = IndexDocumentRequest(
      documentName: documentName,
      content: content,
    );
    try {
      await _client.indexDocument(
        request,
        options: _unaryOptions(longUnaryTimeout),
      );
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<SearchDocumentsResponse> searchDocuments({
    required String query,
    int maxResults = 10,
  }) async {
    final request = SearchDocumentsRequest(
      query: query,
      maxResults: maxResults,
    );
    try {
      return await _client.searchDocuments(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> clearDocuments() async {
    try {
      await _client.clearDocuments(Empty(), options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<ListDocumentsResponse> listDocuments() async {
    try {
      return await _client.listDocuments(Empty(), options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> deleteDocument(String documentName) async {
    final request = DeleteDocumentRequest(documentName: documentName);
    try {
      await _client.deleteDocument(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> approveToolCall({
    required String approvalId,
    required bool approved,
    bool markSafe = false,
  }) async {
    final request = ApproveToolCallRequest(
      approvalId: approvalId,
      approved: approved,
      markSafe: markSafe,
    );
    try {
      await _client.approveToolCall(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> trustMCPServer({
    required String name,
    required String trustStatus,
  }) async {
    final request = TrustMCPServerRequest(name: name, trustStatus: trustStatus);
    try {
      await _client.trustMCPServer(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<SecuritySettings> getSecuritySettings() async {
    try {
      return await _client.getSecuritySettings(
        Empty(),
        options: _unaryOptions(),
      );
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<SecuritySettings> updateSecuritySettings(
    SecuritySettings settings,
  ) async {
    final request = UpdateSecuritySettingsRequest(settings: settings);
    try {
      return await _client.updateSecuritySettings(
        request,
        options: _unaryOptions(),
      );
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<ListSafeCommandsResponse> listSafeCommands() async {
    try {
      return await _client.listSafeCommands(Empty(), options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<SafeCommand> addSafeCommand(String pattern) async {
    final request = AddSafeCommandRequest(pattern: pattern);
    try {
      return await _client.addSafeCommand(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> deleteSafeCommand(String id) async {
    final request = DeleteSafeCommandRequest(id: id);
    try {
      await _client.deleteSafeCommand(request, options: _unaryOptions());
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  @override
  Future<void> shutdown() async {
    await _channel.shutdown();
  }

  /// Maps internal gRPC errors or exceptions to specialized logging/debugging.
  void _handleError(Object error) {
    if (error is GrpcError) {
      // In a production application, we can pipe these to an observability layer/logger.
      debugPrint(
        '[GrpcDaemonClient Error] gRPC Call failed: Code=${error.code}, Message=${error.message}',
      );
    } else {
      debugPrint('[GrpcDaemonClient Error] Unexpected exception: $error');
    }
  }
}
