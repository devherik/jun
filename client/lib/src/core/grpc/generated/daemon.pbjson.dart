// This is a generated file - do not edit.
//
// Generated from daemon.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use emptyDescriptor instead')
const Empty$json = {
  '1': 'Empty',
};

/// Descriptor for `Empty`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List emptyDescriptor =
    $convert.base64Decode('CgVFbXB0eQ==');

@$core.Deprecated('Use chatSessionDescriptor instead')
const ChatSession$json = {
  '1': 'ChatSession',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {
      '1': 'created_at',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'createdAt'
    },
    {
      '1': 'system_prompt_override',
      '3': 4,
      '4': 1,
      '5': 9,
      '10': 'systemPromptOverride'
    },
  ],
};

/// Descriptor for `ChatSession`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatSessionDescriptor = $convert.base64Decode(
    'CgtDaGF0U2Vzc2lvbhIOCgJpZBgBIAEoCVICaWQSFAoFdGl0bGUYAiABKAlSBXRpdGxlEjkKCm'
    'NyZWF0ZWRfYXQYAyABKAsyGi5nb29nbGUucHJvdG9idWYuVGltZXN0YW1wUgljcmVhdGVkQXQS'
    'NAoWc3lzdGVtX3Byb21wdF9vdmVycmlkZRgEIAEoCVIUc3lzdGVtUHJvbXB0T3ZlcnJpZGU=');

@$core.Deprecated('Use messageDescriptor instead')
const Message$json = {
  '1': 'Message',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'session_id', '3': 2, '4': 1, '5': 9, '10': 'sessionId'},
    {'1': 'sender', '3': 3, '4': 1, '5': 9, '10': 'sender'},
    {'1': 'content', '3': 4, '4': 1, '5': 9, '10': 'content'},
    {
      '1': 'created_at',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'createdAt'
    },
  ],
};

/// Descriptor for `Message`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageDescriptor = $convert.base64Decode(
    'CgdNZXNzYWdlEg4KAmlkGAEgASgJUgJpZBIdCgpzZXNzaW9uX2lkGAIgASgJUglzZXNzaW9uSW'
    'QSFgoGc2VuZGVyGAMgASgJUgZzZW5kZXISGAoHY29udGVudBgEIAEoCVIHY29udGVudBI5Cgpj'
    'cmVhdGVkX2F0GAUgASgLMhouZ29vZ2xlLnByb3RvYnVmLlRpbWVzdGFtcFIJY3JlYXRlZEF0');

@$core.Deprecated('Use mCPServerDescriptor instead')
const MCPServer$json = {
  '1': 'MCPServer',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'transport', '3': 2, '4': 1, '5': 9, '10': 'transport'},
    {'1': 'execution_path', '3': 3, '4': 1, '5': 9, '10': 'executionPath'},
    {'1': 'args', '3': 4, '4': 3, '5': 9, '10': 'args'},
    {'1': 'is_active', '3': 5, '4': 1, '5': 8, '10': 'isActive'},
    {'1': 'trust_status', '3': 6, '4': 1, '5': 9, '10': 'trustStatus'},
    {
      '1': 'tools',
      '3': 7,
      '4': 3,
      '5': 11,
      '6': '.daemon.ToolDefinition',
      '10': 'tools'
    },
    {'1': 'is_running', '3': 8, '4': 1, '5': 8, '10': 'isRunning'},
    {
      '1': 'env',
      '3': 9,
      '4': 3,
      '5': 11,
      '6': '.daemon.MCPServer.EnvEntry',
      '10': 'env'
    },
    {
      '1': 'headers',
      '3': 10,
      '4': 3,
      '5': 11,
      '6': '.daemon.MCPServer.HeadersEntry',
      '10': 'headers'
    },
  ],
  '3': [MCPServer_EnvEntry$json, MCPServer_HeadersEntry$json],
};

@$core.Deprecated('Use mCPServerDescriptor instead')
const MCPServer_EnvEntry$json = {
  '1': 'EnvEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
  '7': {'7': true},
};

@$core.Deprecated('Use mCPServerDescriptor instead')
const MCPServer_HeadersEntry$json = {
  '1': 'HeadersEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
  '7': {'7': true},
};

/// Descriptor for `MCPServer`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mCPServerDescriptor = $convert.base64Decode(
    'CglNQ1BTZXJ2ZXISEgoEbmFtZRgBIAEoCVIEbmFtZRIcCgl0cmFuc3BvcnQYAiABKAlSCXRyYW'
    '5zcG9ydBIlCg5leGVjdXRpb25fcGF0aBgDIAEoCVINZXhlY3V0aW9uUGF0aBISCgRhcmdzGAQg'
    'AygJUgRhcmdzEhsKCWlzX2FjdGl2ZRgFIAEoCFIIaXNBY3RpdmUSIQoMdHJ1c3Rfc3RhdHVzGA'
    'YgASgJUgt0cnVzdFN0YXR1cxIsCgV0b29scxgHIAMoCzIWLmRhZW1vbi5Ub29sRGVmaW5pdGlv'
    'blIFdG9vbHMSHQoKaXNfcnVubmluZxgIIAEoCFIJaXNSdW5uaW5nEiwKA2VudhgJIAMoCzIaLm'
    'RhZW1vbi5NQ1BTZXJ2ZXIuRW52RW50cnlSA2VudhI4CgdoZWFkZXJzGAogAygLMh4uZGFlbW9u'
    'Lk1DUFNlcnZlci5IZWFkZXJzRW50cnlSB2hlYWRlcnMaNgoIRW52RW50cnkSEAoDa2V5GAEgAS'
    'gJUgNrZXkSFAoFdmFsdWUYAiABKAlSBXZhbHVlOgI4ARo6CgxIZWFkZXJzRW50cnkSEAoDa2V5'
    'GAEgASgJUgNrZXkSFAoFdmFsdWUYAiABKAlSBXZhbHVlOgI4AQ==');

@$core.Deprecated('Use lLMProviderConfigDescriptor instead')
const LLMProviderConfig$json = {
  '1': 'LLMProviderConfig',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'provider', '3': 2, '4': 1, '5': 9, '10': 'provider'},
    {'1': 'api_key', '3': 3, '4': 1, '5': 9, '10': 'apiKey'},
    {'1': 'base_url', '3': 4, '4': 1, '5': 9, '10': 'baseUrl'},
    {'1': 'is_active', '3': 5, '4': 1, '5': 8, '10': 'isActive'},
  ],
};

/// Descriptor for `LLMProviderConfig`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List lLMProviderConfigDescriptor = $convert.base64Decode(
    'ChFMTE1Qcm92aWRlckNvbmZpZxIOCgJpZBgBIAEoCVICaWQSGgoIcHJvdmlkZXIYAiABKAlSCH'
    'Byb3ZpZGVyEhcKB2FwaV9rZXkYAyABKAlSBmFwaUtleRIZCghiYXNlX3VybBgEIAEoCVIHYmFz'
    'ZVVybBIbCglpc19hY3RpdmUYBSABKAhSCGlzQWN0aXZl');

@$core.Deprecated('Use lLMModelDescriptor instead')
const LLMModel$json = {
  '1': 'LLMModel',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'provider_id', '3': 2, '4': 1, '5': 9, '10': 'providerId'},
    {'1': 'model_name', '3': 3, '4': 1, '5': 9, '10': 'modelName'},
    {'1': 'display_name', '3': 4, '4': 1, '5': 9, '10': 'displayName'},
    {'1': 'is_active', '3': 5, '4': 1, '5': 8, '10': 'isActive'},
    {
      '1': 'created_at',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'createdAt'
    },
  ],
};

/// Descriptor for `LLMModel`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List lLMModelDescriptor = $convert.base64Decode(
    'CghMTE1Nb2RlbBIOCgJpZBgBIAEoCVICaWQSHwoLcHJvdmlkZXJfaWQYAiABKAlSCnByb3ZpZG'
    'VySWQSHQoKbW9kZWxfbmFtZRgDIAEoCVIJbW9kZWxOYW1lEiEKDGRpc3BsYXlfbmFtZRgEIAEo'
    'CVILZGlzcGxheU5hbWUSGwoJaXNfYWN0aXZlGAUgASgIUghpc0FjdGl2ZRI5CgpjcmVhdGVkX2'
    'F0GAYgASgLMhouZ29vZ2xlLnByb3RvYnVmLlRpbWVzdGFtcFIJY3JlYXRlZEF0');

@$core.Deprecated('Use lLMCallTelemetryDescriptor instead')
const LLMCallTelemetry$json = {
  '1': 'LLMCallTelemetry',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'session_id', '3': 2, '4': 1, '5': 9, '10': 'sessionId'},
    {'1': 'model', '3': 3, '4': 1, '5': 9, '10': 'model'},
    {'1': 'prompt_tokens', '3': 4, '4': 1, '5': 5, '10': 'promptTokens'},
    {
      '1': 'completion_tokens',
      '3': 5,
      '4': 1,
      '5': 5,
      '10': 'completionTokens'
    },
    {'1': 'total_tokens', '3': 6, '4': 1, '5': 5, '10': 'totalTokens'},
    {'1': 'duration_ms', '3': 7, '4': 1, '5': 3, '10': 'durationMs'},
    {
      '1': 'created_at',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'createdAt'
    },
  ],
};

/// Descriptor for `LLMCallTelemetry`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List lLMCallTelemetryDescriptor = $convert.base64Decode(
    'ChBMTE1DYWxsVGVsZW1ldHJ5Eg4KAmlkGAEgASgJUgJpZBIdCgpzZXNzaW9uX2lkGAIgASgJUg'
    'lzZXNzaW9uSWQSFAoFbW9kZWwYAyABKAlSBW1vZGVsEiMKDXByb21wdF90b2tlbnMYBCABKAVS'
    'DHByb21wdFRva2VucxIrChFjb21wbGV0aW9uX3Rva2VucxgFIAEoBVIQY29tcGxldGlvblRva2'
    'VucxIhCgx0b3RhbF90b2tlbnMYBiABKAVSC3RvdGFsVG9rZW5zEh8KC2R1cmF0aW9uX21zGAcg'
    'ASgDUgpkdXJhdGlvbk1zEjkKCmNyZWF0ZWRfYXQYCCABKAsyGi5nb29nbGUucHJvdG9idWYuVG'
    'ltZXN0YW1wUgljcmVhdGVkQXQ=');

@$core.Deprecated('Use toolCallTelemetryDescriptor instead')
const ToolCallTelemetry$json = {
  '1': 'ToolCallTelemetry',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'session_id', '3': 2, '4': 1, '5': 9, '10': 'sessionId'},
    {'1': 'llm_call_id', '3': 3, '4': 1, '5': 9, '10': 'llmCallId'},
    {'1': 'tool_name', '3': 4, '4': 1, '5': 9, '10': 'toolName'},
    {'1': 'arguments', '3': 5, '4': 1, '5': 9, '10': 'arguments'},
    {'1': 'status', '3': 6, '4': 1, '5': 9, '10': 'status'},
    {'1': 'duration_ms', '3': 7, '4': 1, '5': 3, '10': 'durationMs'},
    {
      '1': 'created_at',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'createdAt'
    },
  ],
};

/// Descriptor for `ToolCallTelemetry`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List toolCallTelemetryDescriptor = $convert.base64Decode(
    'ChFUb29sQ2FsbFRlbGVtZXRyeRIOCgJpZBgBIAEoCVICaWQSHQoKc2Vzc2lvbl9pZBgCIAEoCV'
    'IJc2Vzc2lvbklkEh4KC2xsbV9jYWxsX2lkGAMgASgJUglsbG1DYWxsSWQSGwoJdG9vbF9uYW1l'
    'GAQgASgJUgh0b29sTmFtZRIcCglhcmd1bWVudHMYBSABKAlSCWFyZ3VtZW50cxIWCgZzdGF0dX'
    'MYBiABKAlSBnN0YXR1cxIfCgtkdXJhdGlvbl9tcxgHIAEoA1IKZHVyYXRpb25NcxI5CgpjcmVh'
    'dGVkX2F0GAggASgLMhouZ29vZ2xlLnByb3RvYnVmLlRpbWVzdGFtcFIJY3JlYXRlZEF0');

@$core.Deprecated('Use createSessionRequestDescriptor instead')
const CreateSessionRequest$json = {
  '1': 'CreateSessionRequest',
  '2': [
    {'1': 'title', '3': 1, '4': 1, '5': 9, '10': 'title'},
    {
      '1': 'system_prompt_override',
      '3': 2,
      '4': 1,
      '5': 9,
      '10': 'systemPromptOverride'
    },
  ],
};

/// Descriptor for `CreateSessionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createSessionRequestDescriptor = $convert.base64Decode(
    'ChRDcmVhdGVTZXNzaW9uUmVxdWVzdBIUCgV0aXRsZRgBIAEoCVIFdGl0bGUSNAoWc3lzdGVtX3'
    'Byb21wdF9vdmVycmlkZRgCIAEoCVIUc3lzdGVtUHJvbXB0T3ZlcnJpZGU=');

@$core.Deprecated('Use createSessionResponseDescriptor instead')
const CreateSessionResponse$json = {
  '1': 'CreateSessionResponse',
  '2': [
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daemon.ChatSession',
      '10': 'session'
    },
  ],
};

/// Descriptor for `CreateSessionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createSessionResponseDescriptor = $convert.base64Decode(
    'ChVDcmVhdGVTZXNzaW9uUmVzcG9uc2USLQoHc2Vzc2lvbhgBIAEoCzITLmRhZW1vbi5DaGF0U2'
    'Vzc2lvblIHc2Vzc2lvbg==');

@$core.Deprecated('Use getSessionRequestDescriptor instead')
const GetSessionRequest$json = {
  '1': 'GetSessionRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
  ],
};

/// Descriptor for `GetSessionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getSessionRequestDescriptor =
    $convert.base64Decode('ChFHZXRTZXNzaW9uUmVxdWVzdBIOCgJpZBgBIAEoCVICaWQ=');

@$core.Deprecated('Use getSessionResponseDescriptor instead')
const GetSessionResponse$json = {
  '1': 'GetSessionResponse',
  '2': [
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daemon.ChatSession',
      '10': 'session'
    },
  ],
};

/// Descriptor for `GetSessionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getSessionResponseDescriptor = $convert.base64Decode(
    'ChJHZXRTZXNzaW9uUmVzcG9uc2USLQoHc2Vzc2lvbhgBIAEoCzITLmRhZW1vbi5DaGF0U2Vzc2'
    'lvblIHc2Vzc2lvbg==');

@$core.Deprecated('Use listSessionsResponseDescriptor instead')
const ListSessionsResponse$json = {
  '1': 'ListSessionsResponse',
  '2': [
    {
      '1': 'sessions',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daemon.ChatSession',
      '10': 'sessions'
    },
  ],
};

/// Descriptor for `ListSessionsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listSessionsResponseDescriptor = $convert.base64Decode(
    'ChRMaXN0U2Vzc2lvbnNSZXNwb25zZRIvCghzZXNzaW9ucxgBIAMoCzITLmRhZW1vbi5DaGF0U2'
    'Vzc2lvblIIc2Vzc2lvbnM=');

@$core.Deprecated('Use deleteSessionRequestDescriptor instead')
const DeleteSessionRequest$json = {
  '1': 'DeleteSessionRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
  ],
};

/// Descriptor for `DeleteSessionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deleteSessionRequestDescriptor = $convert
    .base64Decode('ChREZWxldGVTZXNzaW9uUmVxdWVzdBIOCgJpZBgBIAEoCVICaWQ=');

@$core.Deprecated('Use updateSessionTitleRequestDescriptor instead')
const UpdateSessionTitleRequest$json = {
  '1': 'UpdateSessionTitleRequest',
  '2': [
    {'1': 'session_id', '3': 1, '4': 1, '5': 9, '10': 'sessionId'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
  ],
};

/// Descriptor for `UpdateSessionTitleRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateSessionTitleRequestDescriptor =
    $convert.base64Decode(
        'ChlVcGRhdGVTZXNzaW9uVGl0bGVSZXF1ZXN0Eh0KCnNlc3Npb25faWQYASABKAlSCXNlc3Npb2'
        '5JZBIUCgV0aXRsZRgCIAEoCVIFdGl0bGU=');

@$core.Deprecated('Use getSessionMessagesRequestDescriptor instead')
const GetSessionMessagesRequest$json = {
  '1': 'GetSessionMessagesRequest',
  '2': [
    {'1': 'session_id', '3': 1, '4': 1, '5': 9, '10': 'sessionId'},
  ],
};

/// Descriptor for `GetSessionMessagesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getSessionMessagesRequestDescriptor =
    $convert.base64Decode(
        'ChlHZXRTZXNzaW9uTWVzc2FnZXNSZXF1ZXN0Eh0KCnNlc3Npb25faWQYASABKAlSCXNlc3Npb2'
        '5JZA==');

@$core.Deprecated('Use getSessionMessagesResponseDescriptor instead')
const GetSessionMessagesResponse$json = {
  '1': 'GetSessionMessagesResponse',
  '2': [
    {
      '1': 'messages',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daemon.Message',
      '10': 'messages'
    },
  ],
};

/// Descriptor for `GetSessionMessagesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getSessionMessagesResponseDescriptor =
    $convert.base64Decode(
        'ChpHZXRTZXNzaW9uTWVzc2FnZXNSZXNwb25zZRIrCghtZXNzYWdlcxgBIAMoCzIPLmRhZW1vbi'
        '5NZXNzYWdlUghtZXNzYWdlcw==');

@$core.Deprecated('Use saveLLMProviderRequestDescriptor instead')
const SaveLLMProviderRequest$json = {
  '1': 'SaveLLMProviderRequest',
  '2': [
    {
      '1': 'provider',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daemon.LLMProviderConfig',
      '10': 'provider'
    },
  ],
};

/// Descriptor for `SaveLLMProviderRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List saveLLMProviderRequestDescriptor =
    $convert.base64Decode(
        'ChZTYXZlTExNUHJvdmlkZXJSZXF1ZXN0EjUKCHByb3ZpZGVyGAEgASgLMhkuZGFlbW9uLkxMTV'
        'Byb3ZpZGVyQ29uZmlnUghwcm92aWRlcg==');

@$core.Deprecated('Use listLLMProvidersResponseDescriptor instead')
const ListLLMProvidersResponse$json = {
  '1': 'ListLLMProvidersResponse',
  '2': [
    {
      '1': 'providers',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daemon.LLMProviderConfig',
      '10': 'providers'
    },
  ],
};

/// Descriptor for `ListLLMProvidersResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listLLMProvidersResponseDescriptor =
    $convert.base64Decode(
        'ChhMaXN0TExNUHJvdmlkZXJzUmVzcG9uc2USNwoJcHJvdmlkZXJzGAEgAygLMhkuZGFlbW9uLk'
        'xMTVByb3ZpZGVyQ29uZmlnUglwcm92aWRlcnM=');

@$core.Deprecated('Use deleteLLMProviderRequestDescriptor instead')
const DeleteLLMProviderRequest$json = {
  '1': 'DeleteLLMProviderRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
  ],
};

/// Descriptor for `DeleteLLMProviderRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deleteLLMProviderRequestDescriptor = $convert
    .base64Decode('ChhEZWxldGVMTE1Qcm92aWRlclJlcXVlc3QSDgoCaWQYASABKAlSAmlk');

@$core.Deprecated('Use saveLLMModelRequestDescriptor instead')
const SaveLLMModelRequest$json = {
  '1': 'SaveLLMModelRequest',
  '2': [
    {
      '1': 'model',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daemon.LLMModel',
      '10': 'model'
    },
  ],
};

/// Descriptor for `SaveLLMModelRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List saveLLMModelRequestDescriptor = $convert.base64Decode(
    'ChNTYXZlTExNTW9kZWxSZXF1ZXN0EiYKBW1vZGVsGAEgASgLMhAuZGFlbW9uLkxMTU1vZGVsUg'
    'Vtb2RlbA==');

@$core.Deprecated('Use listLLMModelsRequestDescriptor instead')
const ListLLMModelsRequest$json = {
  '1': 'ListLLMModelsRequest',
  '2': [
    {'1': 'provider_id', '3': 1, '4': 1, '5': 9, '10': 'providerId'},
    {'1': 'active_only', '3': 2, '4': 1, '5': 8, '10': 'activeOnly'},
  ],
};

/// Descriptor for `ListLLMModelsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listLLMModelsRequestDescriptor = $convert.base64Decode(
    'ChRMaXN0TExNTW9kZWxzUmVxdWVzdBIfCgtwcm92aWRlcl9pZBgBIAEoCVIKcHJvdmlkZXJJZB'
    'IfCgthY3RpdmVfb25seRgCIAEoCFIKYWN0aXZlT25seQ==');

@$core.Deprecated('Use listLLMModelsResponseDescriptor instead')
const ListLLMModelsResponse$json = {
  '1': 'ListLLMModelsResponse',
  '2': [
    {
      '1': 'models',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daemon.LLMModel',
      '10': 'models'
    },
  ],
};

/// Descriptor for `ListLLMModelsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listLLMModelsResponseDescriptor = $convert.base64Decode(
    'ChVMaXN0TExNTW9kZWxzUmVzcG9uc2USKAoGbW9kZWxzGAEgAygLMhAuZGFlbW9uLkxMTU1vZG'
    'VsUgZtb2RlbHM=');

@$core.Deprecated('Use deleteLLMModelRequestDescriptor instead')
const DeleteLLMModelRequest$json = {
  '1': 'DeleteLLMModelRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
  ],
};

/// Descriptor for `DeleteLLMModelRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deleteLLMModelRequestDescriptor = $convert
    .base64Decode('ChVEZWxldGVMTE1Nb2RlbFJlcXVlc3QSDgoCaWQYASABKAlSAmlk');

@$core.Deprecated('Use setLLMModelActiveRequestDescriptor instead')
const SetLLMModelActiveRequest$json = {
  '1': 'SetLLMModelActiveRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'is_active', '3': 2, '4': 1, '5': 8, '10': 'isActive'},
  ],
};

/// Descriptor for `SetLLMModelActiveRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setLLMModelActiveRequestDescriptor =
    $convert.base64Decode(
        'ChhTZXRMTE1Nb2RlbEFjdGl2ZVJlcXVlc3QSDgoCaWQYASABKAlSAmlkEhsKCWlzX2FjdGl2ZR'
        'gCIAEoCFIIaXNBY3RpdmU=');

@$core.Deprecated('Use saveMCPServerRequestDescriptor instead')
const SaveMCPServerRequest$json = {
  '1': 'SaveMCPServerRequest',
  '2': [
    {
      '1': 'server',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daemon.MCPServer',
      '10': 'server'
    },
  ],
};

/// Descriptor for `SaveMCPServerRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List saveMCPServerRequestDescriptor = $convert.base64Decode(
    'ChRTYXZlTUNQU2VydmVyUmVxdWVzdBIpCgZzZXJ2ZXIYASABKAsyES5kYWVtb24uTUNQU2Vydm'
    'VyUgZzZXJ2ZXI=');

@$core.Deprecated('Use listMCPServersResponseDescriptor instead')
const ListMCPServersResponse$json = {
  '1': 'ListMCPServersResponse',
  '2': [
    {
      '1': 'servers',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daemon.MCPServer',
      '10': 'servers'
    },
  ],
};

/// Descriptor for `ListMCPServersResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listMCPServersResponseDescriptor =
    $convert.base64Decode(
        'ChZMaXN0TUNQU2VydmVyc1Jlc3BvbnNlEisKB3NlcnZlcnMYASADKAsyES5kYWVtb24uTUNQU2'
        'VydmVyUgdzZXJ2ZXJz');

@$core.Deprecated('Use deleteMCPServerRequestDescriptor instead')
const DeleteMCPServerRequest$json = {
  '1': 'DeleteMCPServerRequest',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `DeleteMCPServerRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deleteMCPServerRequestDescriptor =
    $convert.base64Decode(
        'ChZEZWxldGVNQ1BTZXJ2ZXJSZXF1ZXN0EhIKBG5hbWUYASABKAlSBG5hbWU=');

@$core.Deprecated('Use getLLMCallsRequestDescriptor instead')
const GetLLMCallsRequest$json = {
  '1': 'GetLLMCallsRequest',
  '2': [
    {'1': 'session_id', '3': 1, '4': 1, '5': 9, '10': 'sessionId'},
  ],
};

/// Descriptor for `GetLLMCallsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getLLMCallsRequestDescriptor =
    $convert.base64Decode(
        'ChJHZXRMTE1DYWxsc1JlcXVlc3QSHQoKc2Vzc2lvbl9pZBgBIAEoCVIJc2Vzc2lvbklk');

@$core.Deprecated('Use getLLMCallsResponseDescriptor instead')
const GetLLMCallsResponse$json = {
  '1': 'GetLLMCallsResponse',
  '2': [
    {
      '1': 'calls',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daemon.LLMCallTelemetry',
      '10': 'calls'
    },
  ],
};

/// Descriptor for `GetLLMCallsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getLLMCallsResponseDescriptor = $convert.base64Decode(
    'ChNHZXRMTE1DYWxsc1Jlc3BvbnNlEi4KBWNhbGxzGAEgAygLMhguZGFlbW9uLkxMTUNhbGxUZW'
    'xlbWV0cnlSBWNhbGxz');

@$core.Deprecated('Use getToolCallsRequestDescriptor instead')
const GetToolCallsRequest$json = {
  '1': 'GetToolCallsRequest',
  '2': [
    {'1': 'session_id', '3': 1, '4': 1, '5': 9, '10': 'sessionId'},
  ],
};

/// Descriptor for `GetToolCallsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getToolCallsRequestDescriptor = $convert.base64Decode(
    'ChNHZXRUb29sQ2FsbHNSZXF1ZXN0Eh0KCnNlc3Npb25faWQYASABKAlSCXNlc3Npb25JZA==');

@$core.Deprecated('Use getToolCallsResponseDescriptor instead')
const GetToolCallsResponse$json = {
  '1': 'GetToolCallsResponse',
  '2': [
    {
      '1': 'calls',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daemon.ToolCallTelemetry',
      '10': 'calls'
    },
  ],
};

/// Descriptor for `GetToolCallsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getToolCallsResponseDescriptor = $convert.base64Decode(
    'ChRHZXRUb29sQ2FsbHNSZXNwb25zZRIvCgVjYWxscxgBIAMoCzIZLmRhZW1vbi5Ub29sQ2FsbF'
    'RlbGVtZXRyeVIFY2FsbHM=');

@$core.Deprecated('Use toolDefinitionDescriptor instead')
const ToolDefinition$json = {
  '1': 'ToolDefinition',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 2, '4': 1, '5': 9, '10': 'description'},
    {'1': 'input_schema', '3': 3, '4': 1, '5': 9, '10': 'inputSchema'},
  ],
};

/// Descriptor for `ToolDefinition`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List toolDefinitionDescriptor = $convert.base64Decode(
    'Cg5Ub29sRGVmaW5pdGlvbhISCgRuYW1lGAEgASgJUgRuYW1lEiAKC2Rlc2NyaXB0aW9uGAIgAS'
    'gJUgtkZXNjcmlwdGlvbhIhCgxpbnB1dF9zY2hlbWEYAyABKAlSC2lucHV0U2NoZW1h');

@$core.Deprecated('Use agentDescriptor instead')
const Agent$json = {
  '1': 'Agent',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'system_instructions',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'systemInstructions'
    },
    {
      '1': 'allowed_tools',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.daemon.ToolDefinition',
      '10': 'allowedTools'
    },
  ],
};

/// Descriptor for `Agent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List agentDescriptor = $convert.base64Decode(
    'CgVBZ2VudBIOCgJpZBgBIAEoCVICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZRIvChNzeXN0ZW1faW'
    '5zdHJ1Y3Rpb25zGAMgASgJUhJzeXN0ZW1JbnN0cnVjdGlvbnMSOwoNYWxsb3dlZF90b29scxgE'
    'IAMoCzIWLmRhZW1vbi5Ub29sRGVmaW5pdGlvblIMYWxsb3dlZFRvb2xz');

@$core.Deprecated('Use workflowRequestDescriptor instead')
const WorkflowRequest$json = {
  '1': 'WorkflowRequest',
  '2': [
    {'1': 'session_id', '3': 1, '4': 1, '5': 9, '10': 'sessionId'},
    {
      '1': 'agent',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.daemon.Agent',
      '10': 'agent'
    },
    {'1': 'model_override', '3': 3, '4': 1, '5': 9, '10': 'modelOverride'},
    {'1': 'user_prompt', '3': 4, '4': 1, '5': 9, '10': 'userPrompt'},
  ],
};

/// Descriptor for `WorkflowRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List workflowRequestDescriptor = $convert.base64Decode(
    'Cg9Xb3JrZmxvd1JlcXVlc3QSHQoKc2Vzc2lvbl9pZBgBIAEoCVIJc2Vzc2lvbklkEiMKBWFnZW'
    '50GAIgASgLMg0uZGFlbW9uLkFnZW50UgVhZ2VudBIlCg5tb2RlbF9vdmVycmlkZRgDIAEoCVIN'
    'bW9kZWxPdmVycmlkZRIfCgt1c2VyX3Byb21wdBgEIAEoCVIKdXNlclByb21wdA==');

@$core.Deprecated('Use workflowResponseDescriptor instead')
const WorkflowResponse$json = {
  '1': 'WorkflowResponse',
  '2': [
    {'1': 'token', '3': 1, '4': 1, '5': 9, '9': 0, '10': 'token'},
    {
      '1': 'tool_start',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.daemon.ToolStartEvent',
      '9': 0,
      '10': 'toolStart'
    },
    {
      '1': 'tool_complete',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.daemon.ToolCompleteEvent',
      '9': 0,
      '10': 'toolComplete'
    },
    {
      '1': 'final_response',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'finalResponse'
    },
    {'1': 'error', '3': 5, '4': 1, '5': 9, '9': 0, '10': 'error'},
    {
      '1': 'tool_approval_required',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.daemon.ToolApprovalRequiredEvent',
      '9': 0,
      '10': 'toolApprovalRequired'
    },
  ],
  '8': [
    {'1': 'event'},
  ],
};

/// Descriptor for `WorkflowResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List workflowResponseDescriptor = $convert.base64Decode(
    'ChBXb3JrZmxvd1Jlc3BvbnNlEhYKBXRva2VuGAEgASgJSABSBXRva2VuEjcKCnRvb2xfc3Rhcn'
    'QYAiABKAsyFi5kYWVtb24uVG9vbFN0YXJ0RXZlbnRIAFIJdG9vbFN0YXJ0EkAKDXRvb2xfY29t'
    'cGxldGUYAyABKAsyGS5kYWVtb24uVG9vbENvbXBsZXRlRXZlbnRIAFIMdG9vbENvbXBsZXRlEi'
    'cKDmZpbmFsX3Jlc3BvbnNlGAQgASgJSABSDWZpbmFsUmVzcG9uc2USFgoFZXJyb3IYBSABKAlI'
    'AFIFZXJyb3ISWQoWdG9vbF9hcHByb3ZhbF9yZXF1aXJlZBgGIAEoCzIhLmRhZW1vbi5Ub29sQX'
    'Bwcm92YWxSZXF1aXJlZEV2ZW50SABSFHRvb2xBcHByb3ZhbFJlcXVpcmVkQgcKBWV2ZW50');

@$core.Deprecated('Use toolStartEventDescriptor instead')
const ToolStartEvent$json = {
  '1': 'ToolStartEvent',
  '2': [
    {'1': 'tool_name', '3': 1, '4': 1, '5': 9, '10': 'toolName'},
    {'1': 'arguments', '3': 2, '4': 1, '5': 9, '10': 'arguments'},
  ],
};

/// Descriptor for `ToolStartEvent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List toolStartEventDescriptor = $convert.base64Decode(
    'Cg5Ub29sU3RhcnRFdmVudBIbCgl0b29sX25hbWUYASABKAlSCHRvb2xOYW1lEhwKCWFyZ3VtZW'
    '50cxgCIAEoCVIJYXJndW1lbnRz');

@$core.Deprecated('Use toolApprovalRequiredEventDescriptor instead')
const ToolApprovalRequiredEvent$json = {
  '1': 'ToolApprovalRequiredEvent',
  '2': [
    {'1': 'approval_id', '3': 1, '4': 1, '5': 9, '10': 'approvalId'},
    {'1': 'mcp_server_name', '3': 2, '4': 1, '5': 9, '10': 'mcpServerName'},
    {'1': 'tool_name', '3': 3, '4': 1, '5': 9, '10': 'toolName'},
    {'1': 'arguments', '3': 4, '4': 1, '5': 9, '10': 'arguments'},
  ],
};

/// Descriptor for `ToolApprovalRequiredEvent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List toolApprovalRequiredEventDescriptor = $convert.base64Decode(
    'ChlUb29sQXBwcm92YWxSZXF1aXJlZEV2ZW50Eh8KC2FwcHJvdmFsX2lkGAEgASgJUgphcHByb3'
    'ZhbElkEiYKD21jcF9zZXJ2ZXJfbmFtZRgCIAEoCVINbWNwU2VydmVyTmFtZRIbCgl0b29sX25h'
    'bWUYAyABKAlSCHRvb2xOYW1lEhwKCWFyZ3VtZW50cxgEIAEoCVIJYXJndW1lbnRz');

@$core.Deprecated('Use toolCompleteEventDescriptor instead')
const ToolCompleteEvent$json = {
  '1': 'ToolCompleteEvent',
  '2': [
    {'1': 'tool_name', '3': 1, '4': 1, '5': 9, '10': 'toolName'},
    {'1': 'result', '3': 2, '4': 1, '5': 9, '10': 'result'},
    {'1': 'duration_ms', '3': 3, '4': 1, '5': 3, '10': 'durationMs'},
    {'1': 'status', '3': 4, '4': 1, '5': 9, '10': 'status'},
  ],
};

/// Descriptor for `ToolCompleteEvent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List toolCompleteEventDescriptor = $convert.base64Decode(
    'ChFUb29sQ29tcGxldGVFdmVudBIbCgl0b29sX25hbWUYASABKAlSCHRvb2xOYW1lEhYKBnJlc3'
    'VsdBgCIAEoCVIGcmVzdWx0Eh8KC2R1cmF0aW9uX21zGAMgASgDUgpkdXJhdGlvbk1zEhYKBnN0'
    'YXR1cxgEIAEoCVIGc3RhdHVz');

@$core.Deprecated('Use indexedDocumentDescriptor instead')
const IndexedDocument$json = {
  '1': 'IndexedDocument',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'chunk_count', '3': 2, '4': 1, '5': 5, '10': 'chunkCount'},
    {'1': 'created_at', '3': 3, '4': 1, '5': 9, '10': 'createdAt'},
  ],
};

/// Descriptor for `IndexedDocument`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List indexedDocumentDescriptor = $convert.base64Decode(
    'Cg9JbmRleGVkRG9jdW1lbnQSEgoEbmFtZRgBIAEoCVIEbmFtZRIfCgtjaHVua19jb3VudBgCIA'
    'EoBVIKY2h1bmtDb3VudBIdCgpjcmVhdGVkX2F0GAMgASgJUgljcmVhdGVkQXQ=');

@$core.Deprecated('Use listDocumentsResponseDescriptor instead')
const ListDocumentsResponse$json = {
  '1': 'ListDocumentsResponse',
  '2': [
    {
      '1': 'documents',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daemon.IndexedDocument',
      '10': 'documents'
    },
  ],
};

/// Descriptor for `ListDocumentsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listDocumentsResponseDescriptor = $convert.base64Decode(
    'ChVMaXN0RG9jdW1lbnRzUmVzcG9uc2USNQoJZG9jdW1lbnRzGAEgAygLMhcuZGFlbW9uLkluZG'
    'V4ZWREb2N1bWVudFIJZG9jdW1lbnRz');

@$core.Deprecated('Use deleteDocumentRequestDescriptor instead')
const DeleteDocumentRequest$json = {
  '1': 'DeleteDocumentRequest',
  '2': [
    {'1': 'document_name', '3': 1, '4': 1, '5': 9, '10': 'documentName'},
  ],
};

/// Descriptor for `DeleteDocumentRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deleteDocumentRequestDescriptor = $convert.base64Decode(
    'ChVEZWxldGVEb2N1bWVudFJlcXVlc3QSIwoNZG9jdW1lbnRfbmFtZRgBIAEoCVIMZG9jdW1lbn'
    'ROYW1l');

@$core.Deprecated('Use indexDocumentRequestDescriptor instead')
const IndexDocumentRequest$json = {
  '1': 'IndexDocumentRequest',
  '2': [
    {'1': 'document_name', '3': 1, '4': 1, '5': 9, '10': 'documentName'},
    {'1': 'content', '3': 2, '4': 1, '5': 9, '10': 'content'},
  ],
};

/// Descriptor for `IndexDocumentRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List indexDocumentRequestDescriptor = $convert.base64Decode(
    'ChRJbmRleERvY3VtZW50UmVxdWVzdBIjCg1kb2N1bWVudF9uYW1lGAEgASgJUgxkb2N1bWVudE'
    '5hbWUSGAoHY29udGVudBgCIAEoCVIHY29udGVudA==');

@$core.Deprecated('Use searchDocumentsRequestDescriptor instead')
const SearchDocumentsRequest$json = {
  '1': 'SearchDocumentsRequest',
  '2': [
    {'1': 'query', '3': 1, '4': 1, '5': 9, '10': 'query'},
    {'1': 'max_results', '3': 2, '4': 1, '5': 5, '10': 'maxResults'},
  ],
};

/// Descriptor for `SearchDocumentsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List searchDocumentsRequestDescriptor =
    $convert.base64Decode(
        'ChZTZWFyY2hEb2N1bWVudHNSZXF1ZXN0EhQKBXF1ZXJ5GAEgASgJUgVxdWVyeRIfCgttYXhfcm'
        'VzdWx0cxgCIAEoBVIKbWF4UmVzdWx0cw==');

@$core.Deprecated('Use documentChunkResultDescriptor instead')
const DocumentChunkResult$json = {
  '1': 'DocumentChunkResult',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 5, '10': 'id'},
    {'1': 'document_name', '3': 2, '4': 1, '5': 9, '10': 'documentName'},
    {'1': 'chunk_index', '3': 3, '4': 1, '5': 5, '10': 'chunkIndex'},
    {'1': 'content', '3': 4, '4': 1, '5': 9, '10': 'content'},
    {'1': 'score', '3': 5, '4': 1, '5': 2, '10': 'score'},
  ],
};

/// Descriptor for `DocumentChunkResult`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List documentChunkResultDescriptor = $convert.base64Decode(
    'ChNEb2N1bWVudENodW5rUmVzdWx0Eg4KAmlkGAEgASgFUgJpZBIjCg1kb2N1bWVudF9uYW1lGA'
    'IgASgJUgxkb2N1bWVudE5hbWUSHwoLY2h1bmtfaW5kZXgYAyABKAVSCmNodW5rSW5kZXgSGAoH'
    'Y29udGVudBgEIAEoCVIHY29udGVudBIUCgVzY29yZRgFIAEoAlIFc2NvcmU=');

@$core.Deprecated('Use searchDocumentsResponseDescriptor instead')
const SearchDocumentsResponse$json = {
  '1': 'SearchDocumentsResponse',
  '2': [
    {
      '1': 'results',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daemon.DocumentChunkResult',
      '10': 'results'
    },
  ],
};

/// Descriptor for `SearchDocumentsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List searchDocumentsResponseDescriptor =
    $convert.base64Decode(
        'ChdTZWFyY2hEb2N1bWVudHNSZXNwb25zZRI1CgdyZXN1bHRzGAEgAygLMhsuZGFlbW9uLkRvY3'
        'VtZW50Q2h1bmtSZXN1bHRSB3Jlc3VsdHM=');

@$core.Deprecated('Use archiveSessionRequestDescriptor instead')
const ArchiveSessionRequest$json = {
  '1': 'ArchiveSessionRequest',
  '2': [
    {'1': 'session_id', '3': 1, '4': 1, '5': 9, '10': 'sessionId'},
    {'1': 'max_history_limit', '3': 2, '4': 1, '5': 5, '10': 'maxHistoryLimit'},
  ],
};

/// Descriptor for `ArchiveSessionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List archiveSessionRequestDescriptor = $convert.base64Decode(
    'ChVBcmNoaXZlU2Vzc2lvblJlcXVlc3QSHQoKc2Vzc2lvbl9pZBgBIAEoCVIJc2Vzc2lvbklkEi'
    'oKEW1heF9oaXN0b3J5X2xpbWl0GAIgASgFUg9tYXhIaXN0b3J5TGltaXQ=');

@$core.Deprecated('Use trustMCPServerRequestDescriptor instead')
const TrustMCPServerRequest$json = {
  '1': 'TrustMCPServerRequest',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'trust_status', '3': 2, '4': 1, '5': 9, '10': 'trustStatus'},
  ],
};

/// Descriptor for `TrustMCPServerRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List trustMCPServerRequestDescriptor = $convert.base64Decode(
    'ChVUcnVzdE1DUFNlcnZlclJlcXVlc3QSEgoEbmFtZRgBIAEoCVIEbmFtZRIhCgx0cnVzdF9zdG'
    'F0dXMYAiABKAlSC3RydXN0U3RhdHVz');

@$core.Deprecated('Use approveToolCallRequestDescriptor instead')
const ApproveToolCallRequest$json = {
  '1': 'ApproveToolCallRequest',
  '2': [
    {'1': 'approval_id', '3': 1, '4': 1, '5': 9, '10': 'approvalId'},
    {'1': 'approved', '3': 2, '4': 1, '5': 8, '10': 'approved'},
    {'1': 'mark_safe', '3': 3, '4': 1, '5': 8, '10': 'markSafe'},
  ],
};

/// Descriptor for `ApproveToolCallRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List approveToolCallRequestDescriptor = $convert.base64Decode(
    'ChZBcHByb3ZlVG9vbENhbGxSZXF1ZXN0Eh8KC2FwcHJvdmFsX2lkGAEgASgJUgphcHByb3ZhbE'
    'lkEhoKCGFwcHJvdmVkGAIgASgIUghhcHByb3ZlZBIbCgltYXJrX3NhZmUYAyABKAhSCG1hcmtT'
    'YWZl');

@$core.Deprecated('Use securitySettingsDescriptor instead')
const SecuritySettings$json = {
  '1': 'SecuritySettings',
  '2': [
    {'1': 'sandbox_mode', '3': 1, '4': 1, '5': 9, '10': 'sandboxMode'},
    {'1': 'sandbox_path', '3': 2, '4': 1, '5': 9, '10': 'sandboxPath'},
    {'1': 'allow_file_tools', '3': 3, '4': 1, '5': 8, '10': 'allowFileTools'},
    {
      '1': 'allow_terminal_tool',
      '3': 4,
      '4': 1,
      '5': 8,
      '10': 'allowTerminalTool'
    },
    {
      '1': 'require_terminal_hitl',
      '3': 5,
      '4': 1,
      '5': 8,
      '10': 'requireTerminalHitl'
    },
  ],
};

/// Descriptor for `SecuritySettings`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List securitySettingsDescriptor = $convert.base64Decode(
    'ChBTZWN1cml0eVNldHRpbmdzEiEKDHNhbmRib3hfbW9kZRgBIAEoCVILc2FuZGJveE1vZGUSIQ'
    'oMc2FuZGJveF9wYXRoGAIgASgJUgtzYW5kYm94UGF0aBIoChBhbGxvd19maWxlX3Rvb2xzGAMg'
    'ASgIUg5hbGxvd0ZpbGVUb29scxIuChNhbGxvd190ZXJtaW5hbF90b29sGAQgASgIUhFhbGxvd1'
    'Rlcm1pbmFsVG9vbBIyChVyZXF1aXJlX3Rlcm1pbmFsX2hpdGwYBSABKAhSE3JlcXVpcmVUZXJt'
    'aW5hbEhpdGw=');

@$core.Deprecated('Use updateSecuritySettingsRequestDescriptor instead')
const UpdateSecuritySettingsRequest$json = {
  '1': 'UpdateSecuritySettingsRequest',
  '2': [
    {
      '1': 'settings',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daemon.SecuritySettings',
      '10': 'settings'
    },
  ],
};

/// Descriptor for `UpdateSecuritySettingsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateSecuritySettingsRequestDescriptor =
    $convert.base64Decode(
        'Ch1VcGRhdGVTZWN1cml0eVNldHRpbmdzUmVxdWVzdBI0CghzZXR0aW5ncxgBIAEoCzIYLmRhZW'
        '1vbi5TZWN1cml0eVNldHRpbmdzUghzZXR0aW5ncw==');

@$core.Deprecated('Use safeCommandDescriptor instead')
const SafeCommand$json = {
  '1': 'SafeCommand',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'pattern', '3': 2, '4': 1, '5': 9, '10': 'pattern'},
    {
      '1': 'created_at',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'createdAt'
    },
  ],
};

/// Descriptor for `SafeCommand`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List safeCommandDescriptor = $convert.base64Decode(
    'CgtTYWZlQ29tbWFuZBIOCgJpZBgBIAEoCVICaWQSGAoHcGF0dGVybhgCIAEoCVIHcGF0dGVybh'
    'I5CgpjcmVhdGVkX2F0GAMgASgLMhouZ29vZ2xlLnByb3RvYnVmLlRpbWVzdGFtcFIJY3JlYXRl'
    'ZEF0');

@$core.Deprecated('Use listSafeCommandsResponseDescriptor instead')
const ListSafeCommandsResponse$json = {
  '1': 'ListSafeCommandsResponse',
  '2': [
    {
      '1': 'commands',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daemon.SafeCommand',
      '10': 'commands'
    },
  ],
};

/// Descriptor for `ListSafeCommandsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listSafeCommandsResponseDescriptor =
    $convert.base64Decode(
        'ChhMaXN0U2FmZUNvbW1hbmRzUmVzcG9uc2USLwoIY29tbWFuZHMYASADKAsyEy5kYWVtb24uU2'
        'FmZUNvbW1hbmRSCGNvbW1hbmRz');

@$core.Deprecated('Use addSafeCommandRequestDescriptor instead')
const AddSafeCommandRequest$json = {
  '1': 'AddSafeCommandRequest',
  '2': [
    {'1': 'pattern', '3': 1, '4': 1, '5': 9, '10': 'pattern'},
  ],
};

/// Descriptor for `AddSafeCommandRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List addSafeCommandRequestDescriptor =
    $convert.base64Decode(
        'ChVBZGRTYWZlQ29tbWFuZFJlcXVlc3QSGAoHcGF0dGVybhgBIAEoCVIHcGF0dGVybg==');

@$core.Deprecated('Use deleteSafeCommandRequestDescriptor instead')
const DeleteSafeCommandRequest$json = {
  '1': 'DeleteSafeCommandRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
  ],
};

/// Descriptor for `DeleteSafeCommandRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deleteSafeCommandRequestDescriptor = $convert
    .base64Decode('ChhEZWxldGVTYWZlQ29tbWFuZFJlcXVlc3QSDgoCaWQYASABKAlSAmlk');
