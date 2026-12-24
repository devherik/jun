// This is a generated file - do not edit.
//
// Generated from daemon.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:grpc/service_api.dart' as $grpc;
import 'package:protobuf/protobuf.dart' as $pb;

import 'daemon.pb.dart' as $0;

export 'daemon.pb.dart';

/// Service definition exposing the sidecar API
@$pb.GrpcServiceName('daemon.DaemonService')
class DaemonServiceClient extends $grpc.Client {
  /// The hostname for this service.
  static const $core.String defaultHost = '';

  /// OAuth scopes needed for the client.
  static const $core.List<$core.String> oauthScopes = [
    '',
  ];

  DaemonServiceClient(super.channel, {super.options, super.interceptors});

  /// Chat Session operations
  $grpc.ResponseFuture<$0.CreateSessionResponse> createSession(
    $0.CreateSessionRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$createSession, request, options: options);
  }

  $grpc.ResponseFuture<$0.GetSessionResponse> getSession(
    $0.GetSessionRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getSession, request, options: options);
  }

  $grpc.ResponseFuture<$0.ListSessionsResponse> listSessions(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listSessions, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> deleteSession(
    $0.DeleteSessionRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteSession, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> updateSessionTitle(
    $0.UpdateSessionTitleRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$updateSessionTitle, request, options: options);
  }

  $grpc.ResponseFuture<$0.GetSessionMessagesResponse> getSessionMessages(
    $0.GetSessionMessagesRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getSessionMessages, request, options: options);
  }

  /// LLM Provider BYOK operations
  $grpc.ResponseFuture<$0.Empty> saveLLMProvider(
    $0.SaveLLMProviderRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$saveLLMProvider, request, options: options);
  }

  $grpc.ResponseFuture<$0.ListLLMProvidersResponse> listLLMProviders(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listLLMProviders, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> deleteLLMProvider(
    $0.DeleteLLMProviderRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteLLMProvider, request, options: options);
  }

  /// LLM Model operations
  $grpc.ResponseFuture<$0.Empty> saveLLMModel(
    $0.SaveLLMModelRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$saveLLMModel, request, options: options);
  }

  $grpc.ResponseFuture<$0.ListLLMModelsResponse> listLLMModels(
    $0.ListLLMModelsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listLLMModels, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> deleteLLMModel(
    $0.DeleteLLMModelRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteLLMModel, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> setLLMModelActive(
    $0.SetLLMModelActiveRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$setLLMModelActive, request, options: options);
  }

  /// MCP Server operations
  $grpc.ResponseFuture<$0.Empty> saveMCPServer(
    $0.SaveMCPServerRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$saveMCPServer, request, options: options);
  }

  $grpc.ResponseFuture<$0.ListMCPServersResponse> listMCPServers(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listMCPServers, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> deleteMCPServer(
    $0.DeleteMCPServerRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteMCPServer, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> trustMCPServer(
    $0.TrustMCPServerRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$trustMCPServer, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> approveToolCall(
    $0.ApproveToolCallRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$approveToolCall, request, options: options);
  }

  /// Telemetry operations
  $grpc.ResponseFuture<$0.GetLLMCallsResponse> getLLMCalls(
    $0.GetLLMCallsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getLLMCalls, request, options: options);
  }

  $grpc.ResponseFuture<$0.GetToolCallsResponse> getToolCalls(
    $0.GetToolCallsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getToolCalls, request, options: options);
  }

  /// Configuration Synchronization
  $grpc.ResponseFuture<$0.Empty> syncConfiguration(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$syncConfiguration, request, options: options);
  }

  /// Agent execution (Real-time token & tool execution stream)
  $grpc.ResponseStream<$0.WorkflowResponse> executeWorkflow(
    $0.WorkflowRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(
        _$executeWorkflow, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// Archive Session
  $grpc.ResponseFuture<$0.Empty> archiveSession(
    $0.ArchiveSessionRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$archiveSession, request, options: options);
  }

  /// RAG Document operations
  $grpc.ResponseFuture<$0.Empty> indexDocument(
    $0.IndexDocumentRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$indexDocument, request, options: options);
  }

  $grpc.ResponseFuture<$0.SearchDocumentsResponse> searchDocuments(
    $0.SearchDocumentsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$searchDocuments, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> clearDocuments(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$clearDocuments, request, options: options);
  }

  $grpc.ResponseFuture<$0.ListDocumentsResponse> listDocuments(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listDocuments, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> deleteDocument(
    $0.DeleteDocumentRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteDocument, request, options: options);
  }

  /// Security & Sandbox operations
  $grpc.ResponseFuture<$0.SecuritySettings> getSecuritySettings(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getSecuritySettings, request, options: options);
  }

  $grpc.ResponseFuture<$0.SecuritySettings> updateSecuritySettings(
    $0.UpdateSecuritySettingsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$updateSecuritySettings, request,
        options: options);
  }

  $grpc.ResponseFuture<$0.ListSafeCommandsResponse> listSafeCommands(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listSafeCommands, request, options: options);
  }

  $grpc.ResponseFuture<$0.SafeCommand> addSafeCommand(
    $0.AddSafeCommandRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$addSafeCommand, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> deleteSafeCommand(
    $0.DeleteSafeCommandRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteSafeCommand, request, options: options);
  }

  // method descriptors

  static final _$createSession =
      $grpc.ClientMethod<$0.CreateSessionRequest, $0.CreateSessionResponse>(
          '/daemon.DaemonService/CreateSession',
          ($0.CreateSessionRequest value) => value.writeToBuffer(),
          $0.CreateSessionResponse.fromBuffer);
  static final _$getSession =
      $grpc.ClientMethod<$0.GetSessionRequest, $0.GetSessionResponse>(
          '/daemon.DaemonService/GetSession',
          ($0.GetSessionRequest value) => value.writeToBuffer(),
          $0.GetSessionResponse.fromBuffer);
  static final _$listSessions =
      $grpc.ClientMethod<$0.Empty, $0.ListSessionsResponse>(
          '/daemon.DaemonService/ListSessions',
          ($0.Empty value) => value.writeToBuffer(),
          $0.ListSessionsResponse.fromBuffer);
  static final _$deleteSession =
      $grpc.ClientMethod<$0.DeleteSessionRequest, $0.Empty>(
          '/daemon.DaemonService/DeleteSession',
          ($0.DeleteSessionRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$updateSessionTitle =
      $grpc.ClientMethod<$0.UpdateSessionTitleRequest, $0.Empty>(
          '/daemon.DaemonService/UpdateSessionTitle',
          ($0.UpdateSessionTitleRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$getSessionMessages = $grpc.ClientMethod<
          $0.GetSessionMessagesRequest, $0.GetSessionMessagesResponse>(
      '/daemon.DaemonService/GetSessionMessages',
      ($0.GetSessionMessagesRequest value) => value.writeToBuffer(),
      $0.GetSessionMessagesResponse.fromBuffer);
  static final _$saveLLMProvider =
      $grpc.ClientMethod<$0.SaveLLMProviderRequest, $0.Empty>(
          '/daemon.DaemonService/SaveLLMProvider',
          ($0.SaveLLMProviderRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$listLLMProviders =
      $grpc.ClientMethod<$0.Empty, $0.ListLLMProvidersResponse>(
          '/daemon.DaemonService/ListLLMProviders',
          ($0.Empty value) => value.writeToBuffer(),
          $0.ListLLMProvidersResponse.fromBuffer);
  static final _$deleteLLMProvider =
      $grpc.ClientMethod<$0.DeleteLLMProviderRequest, $0.Empty>(
          '/daemon.DaemonService/DeleteLLMProvider',
          ($0.DeleteLLMProviderRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$saveLLMModel =
      $grpc.ClientMethod<$0.SaveLLMModelRequest, $0.Empty>(
          '/daemon.DaemonService/SaveLLMModel',
          ($0.SaveLLMModelRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$listLLMModels =
      $grpc.ClientMethod<$0.ListLLMModelsRequest, $0.ListLLMModelsResponse>(
          '/daemon.DaemonService/ListLLMModels',
          ($0.ListLLMModelsRequest value) => value.writeToBuffer(),
          $0.ListLLMModelsResponse.fromBuffer);
  static final _$deleteLLMModel =
      $grpc.ClientMethod<$0.DeleteLLMModelRequest, $0.Empty>(
          '/daemon.DaemonService/DeleteLLMModel',
          ($0.DeleteLLMModelRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$setLLMModelActive =
      $grpc.ClientMethod<$0.SetLLMModelActiveRequest, $0.Empty>(
          '/daemon.DaemonService/SetLLMModelActive',
          ($0.SetLLMModelActiveRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$saveMCPServer =
      $grpc.ClientMethod<$0.SaveMCPServerRequest, $0.Empty>(
          '/daemon.DaemonService/SaveMCPServer',
          ($0.SaveMCPServerRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$listMCPServers =
      $grpc.ClientMethod<$0.Empty, $0.ListMCPServersResponse>(
          '/daemon.DaemonService/ListMCPServers',
          ($0.Empty value) => value.writeToBuffer(),
          $0.ListMCPServersResponse.fromBuffer);
  static final _$deleteMCPServer =
      $grpc.ClientMethod<$0.DeleteMCPServerRequest, $0.Empty>(
          '/daemon.DaemonService/DeleteMCPServer',
          ($0.DeleteMCPServerRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$trustMCPServer =
      $grpc.ClientMethod<$0.TrustMCPServerRequest, $0.Empty>(
          '/daemon.DaemonService/TrustMCPServer',
          ($0.TrustMCPServerRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$approveToolCall =
      $grpc.ClientMethod<$0.ApproveToolCallRequest, $0.Empty>(
          '/daemon.DaemonService/ApproveToolCall',
          ($0.ApproveToolCallRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$getLLMCalls =
      $grpc.ClientMethod<$0.GetLLMCallsRequest, $0.GetLLMCallsResponse>(
          '/daemon.DaemonService/GetLLMCalls',
          ($0.GetLLMCallsRequest value) => value.writeToBuffer(),
          $0.GetLLMCallsResponse.fromBuffer);
  static final _$getToolCalls =
      $grpc.ClientMethod<$0.GetToolCallsRequest, $0.GetToolCallsResponse>(
          '/daemon.DaemonService/GetToolCalls',
          ($0.GetToolCallsRequest value) => value.writeToBuffer(),
          $0.GetToolCallsResponse.fromBuffer);
  static final _$syncConfiguration = $grpc.ClientMethod<$0.Empty, $0.Empty>(
      '/daemon.DaemonService/SyncConfiguration',
      ($0.Empty value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$executeWorkflow =
      $grpc.ClientMethod<$0.WorkflowRequest, $0.WorkflowResponse>(
          '/daemon.DaemonService/ExecuteWorkflow',
          ($0.WorkflowRequest value) => value.writeToBuffer(),
          $0.WorkflowResponse.fromBuffer);
  static final _$archiveSession =
      $grpc.ClientMethod<$0.ArchiveSessionRequest, $0.Empty>(
          '/daemon.DaemonService/ArchiveSession',
          ($0.ArchiveSessionRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$indexDocument =
      $grpc.ClientMethod<$0.IndexDocumentRequest, $0.Empty>(
          '/daemon.DaemonService/IndexDocument',
          ($0.IndexDocumentRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$searchDocuments =
      $grpc.ClientMethod<$0.SearchDocumentsRequest, $0.SearchDocumentsResponse>(
          '/daemon.DaemonService/SearchDocuments',
          ($0.SearchDocumentsRequest value) => value.writeToBuffer(),
          $0.SearchDocumentsResponse.fromBuffer);
  static final _$clearDocuments = $grpc.ClientMethod<$0.Empty, $0.Empty>(
      '/daemon.DaemonService/ClearDocuments',
      ($0.Empty value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$listDocuments =
      $grpc.ClientMethod<$0.Empty, $0.ListDocumentsResponse>(
          '/daemon.DaemonService/ListDocuments',
          ($0.Empty value) => value.writeToBuffer(),
          $0.ListDocumentsResponse.fromBuffer);
  static final _$deleteDocument =
      $grpc.ClientMethod<$0.DeleteDocumentRequest, $0.Empty>(
          '/daemon.DaemonService/DeleteDocument',
          ($0.DeleteDocumentRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$getSecuritySettings =
      $grpc.ClientMethod<$0.Empty, $0.SecuritySettings>(
          '/daemon.DaemonService/GetSecuritySettings',
          ($0.Empty value) => value.writeToBuffer(),
          $0.SecuritySettings.fromBuffer);
  static final _$updateSecuritySettings =
      $grpc.ClientMethod<$0.UpdateSecuritySettingsRequest, $0.SecuritySettings>(
          '/daemon.DaemonService/UpdateSecuritySettings',
          ($0.UpdateSecuritySettingsRequest value) => value.writeToBuffer(),
          $0.SecuritySettings.fromBuffer);
  static final _$listSafeCommands =
      $grpc.ClientMethod<$0.Empty, $0.ListSafeCommandsResponse>(
          '/daemon.DaemonService/ListSafeCommands',
          ($0.Empty value) => value.writeToBuffer(),
          $0.ListSafeCommandsResponse.fromBuffer);
  static final _$addSafeCommand =
      $grpc.ClientMethod<$0.AddSafeCommandRequest, $0.SafeCommand>(
          '/daemon.DaemonService/AddSafeCommand',
          ($0.AddSafeCommandRequest value) => value.writeToBuffer(),
          $0.SafeCommand.fromBuffer);
  static final _$deleteSafeCommand =
      $grpc.ClientMethod<$0.DeleteSafeCommandRequest, $0.Empty>(
          '/daemon.DaemonService/DeleteSafeCommand',
          ($0.DeleteSafeCommandRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
}

@$pb.GrpcServiceName('daemon.DaemonService')
abstract class DaemonServiceBase extends $grpc.Service {
  $core.String get $name => 'daemon.DaemonService';

  DaemonServiceBase() {
    $addMethod(
        $grpc.ServiceMethod<$0.CreateSessionRequest, $0.CreateSessionResponse>(
            'CreateSession',
            createSession_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.CreateSessionRequest.fromBuffer(value),
            ($0.CreateSessionResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.GetSessionRequest, $0.GetSessionResponse>(
        'GetSession',
        getSession_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.GetSessionRequest.fromBuffer(value),
        ($0.GetSessionResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.ListSessionsResponse>(
        'ListSessions',
        listSessions_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.ListSessionsResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.DeleteSessionRequest, $0.Empty>(
        'DeleteSession',
        deleteSession_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.DeleteSessionRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.UpdateSessionTitleRequest, $0.Empty>(
        'UpdateSessionTitle',
        updateSessionTitle_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.UpdateSessionTitleRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.GetSessionMessagesRequest,
            $0.GetSessionMessagesResponse>(
        'GetSessionMessages',
        getSessionMessages_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.GetSessionMessagesRequest.fromBuffer(value),
        ($0.GetSessionMessagesResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SaveLLMProviderRequest, $0.Empty>(
        'SaveLLMProvider',
        saveLLMProvider_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.SaveLLMProviderRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.ListLLMProvidersResponse>(
        'ListLLMProviders',
        listLLMProviders_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.ListLLMProvidersResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.DeleteLLMProviderRequest, $0.Empty>(
        'DeleteLLMProvider',
        deleteLLMProvider_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.DeleteLLMProviderRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SaveLLMModelRequest, $0.Empty>(
        'SaveLLMModel',
        saveLLMModel_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.SaveLLMModelRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.ListLLMModelsRequest, $0.ListLLMModelsResponse>(
            'ListLLMModels',
            listLLMModels_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.ListLLMModelsRequest.fromBuffer(value),
            ($0.ListLLMModelsResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.DeleteLLMModelRequest, $0.Empty>(
        'DeleteLLMModel',
        deleteLLMModel_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.DeleteLLMModelRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SetLLMModelActiveRequest, $0.Empty>(
        'SetLLMModelActive',
        setLLMModelActive_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.SetLLMModelActiveRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SaveMCPServerRequest, $0.Empty>(
        'SaveMCPServer',
        saveMCPServer_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.SaveMCPServerRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.ListMCPServersResponse>(
        'ListMCPServers',
        listMCPServers_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.ListMCPServersResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.DeleteMCPServerRequest, $0.Empty>(
        'DeleteMCPServer',
        deleteMCPServer_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.DeleteMCPServerRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.TrustMCPServerRequest, $0.Empty>(
        'TrustMCPServer',
        trustMCPServer_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.TrustMCPServerRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ApproveToolCallRequest, $0.Empty>(
        'ApproveToolCall',
        approveToolCall_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.ApproveToolCallRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.GetLLMCallsRequest, $0.GetLLMCallsResponse>(
            'GetLLMCalls',
            getLLMCalls_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.GetLLMCallsRequest.fromBuffer(value),
            ($0.GetLLMCallsResponse value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.GetToolCallsRequest, $0.GetToolCallsResponse>(
            'GetToolCalls',
            getToolCalls_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.GetToolCallsRequest.fromBuffer(value),
            ($0.GetToolCallsResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.Empty>(
        'SyncConfiguration',
        syncConfiguration_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.WorkflowRequest, $0.WorkflowResponse>(
        'ExecuteWorkflow',
        executeWorkflow_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.WorkflowRequest.fromBuffer(value),
        ($0.WorkflowResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ArchiveSessionRequest, $0.Empty>(
        'ArchiveSession',
        archiveSession_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.ArchiveSessionRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.IndexDocumentRequest, $0.Empty>(
        'IndexDocument',
        indexDocument_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.IndexDocumentRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SearchDocumentsRequest,
            $0.SearchDocumentsResponse>(
        'SearchDocuments',
        searchDocuments_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.SearchDocumentsRequest.fromBuffer(value),
        ($0.SearchDocumentsResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.Empty>(
        'ClearDocuments',
        clearDocuments_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.ListDocumentsResponse>(
        'ListDocuments',
        listDocuments_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.ListDocumentsResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.DeleteDocumentRequest, $0.Empty>(
        'DeleteDocument',
        deleteDocument_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.DeleteDocumentRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.SecuritySettings>(
        'GetSecuritySettings',
        getSecuritySettings_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.SecuritySettings value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.UpdateSecuritySettingsRequest,
            $0.SecuritySettings>(
        'UpdateSecuritySettings',
        updateSecuritySettings_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.UpdateSecuritySettingsRequest.fromBuffer(value),
        ($0.SecuritySettings value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.ListSafeCommandsResponse>(
        'ListSafeCommands',
        listSafeCommands_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.ListSafeCommandsResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.AddSafeCommandRequest, $0.SafeCommand>(
        'AddSafeCommand',
        addSafeCommand_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.AddSafeCommandRequest.fromBuffer(value),
        ($0.SafeCommand value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.DeleteSafeCommandRequest, $0.Empty>(
        'DeleteSafeCommand',
        deleteSafeCommand_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.DeleteSafeCommandRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
  }

  $async.Future<$0.CreateSessionResponse> createSession_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.CreateSessionRequest> $request) async {
    return createSession($call, await $request);
  }

  $async.Future<$0.CreateSessionResponse> createSession(
      $grpc.ServiceCall call, $0.CreateSessionRequest request);

  $async.Future<$0.GetSessionResponse> getSession_Pre($grpc.ServiceCall $call,
      $async.Future<$0.GetSessionRequest> $request) async {
    return getSession($call, await $request);
  }

  $async.Future<$0.GetSessionResponse> getSession(
      $grpc.ServiceCall call, $0.GetSessionRequest request);

  $async.Future<$0.ListSessionsResponse> listSessions_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return listSessions($call, await $request);
  }

  $async.Future<$0.ListSessionsResponse> listSessions(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.Empty> deleteSession_Pre($grpc.ServiceCall $call,
      $async.Future<$0.DeleteSessionRequest> $request) async {
    return deleteSession($call, await $request);
  }

  $async.Future<$0.Empty> deleteSession(
      $grpc.ServiceCall call, $0.DeleteSessionRequest request);

  $async.Future<$0.Empty> updateSessionTitle_Pre($grpc.ServiceCall $call,
      $async.Future<$0.UpdateSessionTitleRequest> $request) async {
    return updateSessionTitle($call, await $request);
  }

  $async.Future<$0.Empty> updateSessionTitle(
      $grpc.ServiceCall call, $0.UpdateSessionTitleRequest request);

  $async.Future<$0.GetSessionMessagesResponse> getSessionMessages_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.GetSessionMessagesRequest> $request) async {
    return getSessionMessages($call, await $request);
  }

  $async.Future<$0.GetSessionMessagesResponse> getSessionMessages(
      $grpc.ServiceCall call, $0.GetSessionMessagesRequest request);

  $async.Future<$0.Empty> saveLLMProvider_Pre($grpc.ServiceCall $call,
      $async.Future<$0.SaveLLMProviderRequest> $request) async {
    return saveLLMProvider($call, await $request);
  }

  $async.Future<$0.Empty> saveLLMProvider(
      $grpc.ServiceCall call, $0.SaveLLMProviderRequest request);

  $async.Future<$0.ListLLMProvidersResponse> listLLMProviders_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return listLLMProviders($call, await $request);
  }

  $async.Future<$0.ListLLMProvidersResponse> listLLMProviders(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.Empty> deleteLLMProvider_Pre($grpc.ServiceCall $call,
      $async.Future<$0.DeleteLLMProviderRequest> $request) async {
    return deleteLLMProvider($call, await $request);
  }

  $async.Future<$0.Empty> deleteLLMProvider(
      $grpc.ServiceCall call, $0.DeleteLLMProviderRequest request);

  $async.Future<$0.Empty> saveLLMModel_Pre($grpc.ServiceCall $call,
      $async.Future<$0.SaveLLMModelRequest> $request) async {
    return saveLLMModel($call, await $request);
  }

  $async.Future<$0.Empty> saveLLMModel(
      $grpc.ServiceCall call, $0.SaveLLMModelRequest request);

  $async.Future<$0.ListLLMModelsResponse> listLLMModels_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.ListLLMModelsRequest> $request) async {
    return listLLMModels($call, await $request);
  }

  $async.Future<$0.ListLLMModelsResponse> listLLMModels(
      $grpc.ServiceCall call, $0.ListLLMModelsRequest request);

  $async.Future<$0.Empty> deleteLLMModel_Pre($grpc.ServiceCall $call,
      $async.Future<$0.DeleteLLMModelRequest> $request) async {
    return deleteLLMModel($call, await $request);
  }

  $async.Future<$0.Empty> deleteLLMModel(
      $grpc.ServiceCall call, $0.DeleteLLMModelRequest request);

  $async.Future<$0.Empty> setLLMModelActive_Pre($grpc.ServiceCall $call,
      $async.Future<$0.SetLLMModelActiveRequest> $request) async {
    return setLLMModelActive($call, await $request);
  }

  $async.Future<$0.Empty> setLLMModelActive(
      $grpc.ServiceCall call, $0.SetLLMModelActiveRequest request);

  $async.Future<$0.Empty> saveMCPServer_Pre($grpc.ServiceCall $call,
      $async.Future<$0.SaveMCPServerRequest> $request) async {
    return saveMCPServer($call, await $request);
  }

  $async.Future<$0.Empty> saveMCPServer(
      $grpc.ServiceCall call, $0.SaveMCPServerRequest request);

  $async.Future<$0.ListMCPServersResponse> listMCPServers_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return listMCPServers($call, await $request);
  }

  $async.Future<$0.ListMCPServersResponse> listMCPServers(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.Empty> deleteMCPServer_Pre($grpc.ServiceCall $call,
      $async.Future<$0.DeleteMCPServerRequest> $request) async {
    return deleteMCPServer($call, await $request);
  }

  $async.Future<$0.Empty> deleteMCPServer(
      $grpc.ServiceCall call, $0.DeleteMCPServerRequest request);

  $async.Future<$0.Empty> trustMCPServer_Pre($grpc.ServiceCall $call,
      $async.Future<$0.TrustMCPServerRequest> $request) async {
    return trustMCPServer($call, await $request);
  }

  $async.Future<$0.Empty> trustMCPServer(
      $grpc.ServiceCall call, $0.TrustMCPServerRequest request);

  $async.Future<$0.Empty> approveToolCall_Pre($grpc.ServiceCall $call,
      $async.Future<$0.ApproveToolCallRequest> $request) async {
    return approveToolCall($call, await $request);
  }

  $async.Future<$0.Empty> approveToolCall(
      $grpc.ServiceCall call, $0.ApproveToolCallRequest request);

  $async.Future<$0.GetLLMCallsResponse> getLLMCalls_Pre($grpc.ServiceCall $call,
      $async.Future<$0.GetLLMCallsRequest> $request) async {
    return getLLMCalls($call, await $request);
  }

  $async.Future<$0.GetLLMCallsResponse> getLLMCalls(
      $grpc.ServiceCall call, $0.GetLLMCallsRequest request);

  $async.Future<$0.GetToolCallsResponse> getToolCalls_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.GetToolCallsRequest> $request) async {
    return getToolCalls($call, await $request);
  }

  $async.Future<$0.GetToolCallsResponse> getToolCalls(
      $grpc.ServiceCall call, $0.GetToolCallsRequest request);

  $async.Future<$0.Empty> syncConfiguration_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return syncConfiguration($call, await $request);
  }

  $async.Future<$0.Empty> syncConfiguration(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Stream<$0.WorkflowResponse> executeWorkflow_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.WorkflowRequest> $request) async* {
    yield* executeWorkflow($call, await $request);
  }

  $async.Stream<$0.WorkflowResponse> executeWorkflow(
      $grpc.ServiceCall call, $0.WorkflowRequest request);

  $async.Future<$0.Empty> archiveSession_Pre($grpc.ServiceCall $call,
      $async.Future<$0.ArchiveSessionRequest> $request) async {
    return archiveSession($call, await $request);
  }

  $async.Future<$0.Empty> archiveSession(
      $grpc.ServiceCall call, $0.ArchiveSessionRequest request);

  $async.Future<$0.Empty> indexDocument_Pre($grpc.ServiceCall $call,
      $async.Future<$0.IndexDocumentRequest> $request) async {
    return indexDocument($call, await $request);
  }

  $async.Future<$0.Empty> indexDocument(
      $grpc.ServiceCall call, $0.IndexDocumentRequest request);

  $async.Future<$0.SearchDocumentsResponse> searchDocuments_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.SearchDocumentsRequest> $request) async {
    return searchDocuments($call, await $request);
  }

  $async.Future<$0.SearchDocumentsResponse> searchDocuments(
      $grpc.ServiceCall call, $0.SearchDocumentsRequest request);

  $async.Future<$0.Empty> clearDocuments_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return clearDocuments($call, await $request);
  }

  $async.Future<$0.Empty> clearDocuments(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.ListDocumentsResponse> listDocuments_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return listDocuments($call, await $request);
  }

  $async.Future<$0.ListDocumentsResponse> listDocuments(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.Empty> deleteDocument_Pre($grpc.ServiceCall $call,
      $async.Future<$0.DeleteDocumentRequest> $request) async {
    return deleteDocument($call, await $request);
  }

  $async.Future<$0.Empty> deleteDocument(
      $grpc.ServiceCall call, $0.DeleteDocumentRequest request);

  $async.Future<$0.SecuritySettings> getSecuritySettings_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return getSecuritySettings($call, await $request);
  }

  $async.Future<$0.SecuritySettings> getSecuritySettings(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.SecuritySettings> updateSecuritySettings_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.UpdateSecuritySettingsRequest> $request) async {
    return updateSecuritySettings($call, await $request);
  }

  $async.Future<$0.SecuritySettings> updateSecuritySettings(
      $grpc.ServiceCall call, $0.UpdateSecuritySettingsRequest request);

  $async.Future<$0.ListSafeCommandsResponse> listSafeCommands_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return listSafeCommands($call, await $request);
  }

  $async.Future<$0.ListSafeCommandsResponse> listSafeCommands(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.SafeCommand> addSafeCommand_Pre($grpc.ServiceCall $call,
      $async.Future<$0.AddSafeCommandRequest> $request) async {
    return addSafeCommand($call, await $request);
  }

  $async.Future<$0.SafeCommand> addSafeCommand(
      $grpc.ServiceCall call, $0.AddSafeCommandRequest request);

  $async.Future<$0.Empty> deleteSafeCommand_Pre($grpc.ServiceCall $call,
      $async.Future<$0.DeleteSafeCommandRequest> $request) async {
    return deleteSafeCommand($call, await $request);
  }

  $async.Future<$0.Empty> deleteSafeCommand(
      $grpc.ServiceCall call, $0.DeleteSafeCommandRequest request);
}
