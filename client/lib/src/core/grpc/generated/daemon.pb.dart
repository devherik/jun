// This is a generated file - do not edit.
//
// Generated from daemon.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart'
    as $1;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

/// Empty represents a request or response carrying no parameters.
class Empty extends $pb.GeneratedMessage {
  factory Empty() => Empty._();

  Empty._();

  factory Empty.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Empty()..mergeFromBuffer(data, registry);
  factory Empty.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Empty()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Empty',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: Empty.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Empty clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Empty copyWith(void Function(Empty) updates) =>
      super.copyWith((message) => updates(message as Empty)) as Empty;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Empty() / Empty.new instead')
  static Empty create() => Empty._();
  static $pb.GeneratedMessage $_createMessage() => Empty._();
  @$core.override
  Empty createEmptyInstance() => Empty._();
  @$core.pragma('dart2js:noInline')
  static Empty getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Empty>(Empty.$_createMessage);
  static Empty? _defaultInstance;
}

/// ChatSession message model.
class ChatSession extends $pb.GeneratedMessage {
  factory ChatSession({
    $core.String? id,
    $core.String? title,
    $1.Timestamp? createdAt,
    $core.String? systemPromptOverride,
  }) {
    final result = ChatSession._();
    if (id != null) result.id = id;
    if (title != null) result.title = title;
    if (createdAt != null) result.createdAt = createdAt;
    if (systemPromptOverride != null)
      result.systemPromptOverride = systemPromptOverride;
    return result;
  }

  ChatSession._();

  factory ChatSession.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChatSession()..mergeFromBuffer(data, registry);
  factory ChatSession.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChatSession()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChatSession',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ChatSession.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOM<$1.Timestamp>(3, _omitFieldNames ? '' : 'createdAt',
        subBuilder: $1.Timestamp.$_createMessage)
    ..aOS(4, _omitFieldNames ? '' : 'systemPromptOverride')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChatSession clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChatSession copyWith(void Function(ChatSession) updates) =>
      super.copyWith((message) => updates(message as ChatSession))
          as ChatSession;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ChatSession() / ChatSession.new instead')
  static ChatSession create() => ChatSession._();
  static $pb.GeneratedMessage $_createMessage() => ChatSession._();
  @$core.override
  ChatSession createEmptyInstance() => ChatSession._();
  @$core.pragma('dart2js:noInline')
  static ChatSession getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ChatSession>(
          ChatSession.$_createMessage);
  static ChatSession? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $1.Timestamp get createdAt => $_getN(2);
  @$pb.TagNumber(3)
  set createdAt($1.Timestamp value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasCreatedAt() => $_has(2);
  @$pb.TagNumber(3)
  void clearCreatedAt() => $_clearField(3);
  @$pb.TagNumber(3)
  $1.Timestamp ensureCreatedAt() => $_ensure(2);

  @$pb.TagNumber(4)
  $core.String get systemPromptOverride => $_getSZ(3);
  @$pb.TagNumber(4)
  set systemPromptOverride($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSystemPromptOverride() => $_has(3);
  @$pb.TagNumber(4)
  void clearSystemPromptOverride() => $_clearField(4);
}

/// Message model.
class Message extends $pb.GeneratedMessage {
  factory Message({
    $core.String? id,
    $core.String? sessionId,
    $core.String? sender,
    $core.String? content,
    $1.Timestamp? createdAt,
  }) {
    final result = Message._();
    if (id != null) result.id = id;
    if (sessionId != null) result.sessionId = sessionId;
    if (sender != null) result.sender = sender;
    if (content != null) result.content = content;
    if (createdAt != null) result.createdAt = createdAt;
    return result;
  }

  Message._();

  factory Message.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Message()..mergeFromBuffer(data, registry);
  factory Message.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Message()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Message',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: Message.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'sessionId')
    ..aOS(3, _omitFieldNames ? '' : 'sender')
    ..aOS(4, _omitFieldNames ? '' : 'content')
    ..aOM<$1.Timestamp>(5, _omitFieldNames ? '' : 'createdAt',
        subBuilder: $1.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Message clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Message copyWith(void Function(Message) updates) =>
      super.copyWith((message) => updates(message as Message)) as Message;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Message() / Message.new instead')
  static Message create() => Message._();
  static $pb.GeneratedMessage $_createMessage() => Message._();
  @$core.override
  Message createEmptyInstance() => Message._();
  @$core.pragma('dart2js:noInline')
  static Message getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Message>(Message.$_createMessage);
  static Message? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get sessionId => $_getSZ(1);
  @$pb.TagNumber(2)
  set sessionId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSessionId() => $_has(1);
  @$pb.TagNumber(2)
  void clearSessionId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get sender => $_getSZ(2);
  @$pb.TagNumber(3)
  set sender($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSender() => $_has(2);
  @$pb.TagNumber(3)
  void clearSender() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get content => $_getSZ(3);
  @$pb.TagNumber(4)
  set content($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasContent() => $_has(3);
  @$pb.TagNumber(4)
  void clearContent() => $_clearField(4);

  @$pb.TagNumber(5)
  $1.Timestamp get createdAt => $_getN(4);
  @$pb.TagNumber(5)
  set createdAt($1.Timestamp value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasCreatedAt() => $_has(4);
  @$pb.TagNumber(5)
  void clearCreatedAt() => $_clearField(5);
  @$pb.TagNumber(5)
  $1.Timestamp ensureCreatedAt() => $_ensure(4);
}

/// MCPServer config model.
class MCPServer extends $pb.GeneratedMessage {
  factory MCPServer({
    $core.String? name,
    $core.String? transport,
    $core.String? executionPath,
    $core.Iterable<$core.String>? args,
    $core.bool? isActive,
    $core.String? trustStatus,
    $core.Iterable<ToolDefinition>? tools,
    $core.bool? isRunning,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? env,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? headers,
  }) {
    final result = MCPServer._();
    if (name != null) result.name = name;
    if (transport != null) result.transport = transport;
    if (executionPath != null) result.executionPath = executionPath;
    if (args != null) result.args.addAll(args);
    if (isActive != null) result.isActive = isActive;
    if (trustStatus != null) result.trustStatus = trustStatus;
    if (tools != null) result.tools.addAll(tools);
    if (isRunning != null) result.isRunning = isRunning;
    if (env != null) result.env.addEntries(env);
    if (headers != null) result.headers.addEntries(headers);
    return result;
  }

  MCPServer._();

  factory MCPServer.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MCPServer()..mergeFromBuffer(data, registry);
  factory MCPServer.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MCPServer()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MCPServer',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: MCPServer.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'transport')
    ..aOS(3, _omitFieldNames ? '' : 'executionPath')
    ..pPS(4, _omitFieldNames ? '' : 'args')
    ..aOB(5, _omitFieldNames ? '' : 'isActive')
    ..aOS(6, _omitFieldNames ? '' : 'trustStatus')
    ..pPM<ToolDefinition>(7, _omitFieldNames ? '' : 'tools',
        subBuilder: ToolDefinition.$_createMessage)
    ..aOB(8, _omitFieldNames ? '' : 'isRunning')
    ..m<$core.String, $core.String>(9, _omitFieldNames ? '' : 'env',
        entryClassName: 'MCPServer.EnvEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('daemon'))
    ..m<$core.String, $core.String>(10, _omitFieldNames ? '' : 'headers',
        entryClassName: 'MCPServer.HeadersEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('daemon'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MCPServer clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MCPServer copyWith(void Function(MCPServer) updates) =>
      super.copyWith((message) => updates(message as MCPServer)) as MCPServer;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MCPServer() / MCPServer.new instead')
  static MCPServer create() => MCPServer._();
  static $pb.GeneratedMessage $_createMessage() => MCPServer._();
  @$core.override
  MCPServer createEmptyInstance() => MCPServer._();
  @$core.pragma('dart2js:noInline')
  static MCPServer getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MCPServer>(MCPServer.$_createMessage);
  static MCPServer? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get transport => $_getSZ(1);
  @$pb.TagNumber(2)
  set transport($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTransport() => $_has(1);
  @$pb.TagNumber(2)
  void clearTransport() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get executionPath => $_getSZ(2);
  @$pb.TagNumber(3)
  set executionPath($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasExecutionPath() => $_has(2);
  @$pb.TagNumber(3)
  void clearExecutionPath() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$core.String> get args => $_getList(3);

  @$pb.TagNumber(5)
  $core.bool get isActive => $_getBF(4);
  @$pb.TagNumber(5)
  set isActive($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasIsActive() => $_has(4);
  @$pb.TagNumber(5)
  void clearIsActive() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get trustStatus => $_getSZ(5);
  @$pb.TagNumber(6)
  set trustStatus($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTrustStatus() => $_has(5);
  @$pb.TagNumber(6)
  void clearTrustStatus() => $_clearField(6);

  @$pb.TagNumber(7)
  $pb.PbList<ToolDefinition> get tools => $_getList(6);

  @$pb.TagNumber(8)
  $core.bool get isRunning => $_getBF(7);
  @$pb.TagNumber(8)
  set isRunning($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasIsRunning() => $_has(7);
  @$pb.TagNumber(8)
  void clearIsRunning() => $_clearField(8);

  @$pb.TagNumber(9)
  $pb.PbMap<$core.String, $core.String> get env => $_getMap(8);

  @$pb.TagNumber(10)
  $pb.PbMap<$core.String, $core.String> get headers => $_getMap(9);
}

/// LLMProviderConfig model.
class LLMProviderConfig extends $pb.GeneratedMessage {
  factory LLMProviderConfig({
    $core.String? id,
    $core.String? provider,
    $core.String? apiKey,
    $core.String? baseUrl,
    $core.bool? isActive,
  }) {
    final result = LLMProviderConfig._();
    if (id != null) result.id = id;
    if (provider != null) result.provider = provider;
    if (apiKey != null) result.apiKey = apiKey;
    if (baseUrl != null) result.baseUrl = baseUrl;
    if (isActive != null) result.isActive = isActive;
    return result;
  }

  LLMProviderConfig._();

  factory LLMProviderConfig.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LLMProviderConfig()..mergeFromBuffer(data, registry);
  factory LLMProviderConfig.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LLMProviderConfig()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LLMProviderConfig',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: LLMProviderConfig.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'provider')
    ..aOS(3, _omitFieldNames ? '' : 'apiKey')
    ..aOS(4, _omitFieldNames ? '' : 'baseUrl')
    ..aOB(5, _omitFieldNames ? '' : 'isActive')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LLMProviderConfig clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LLMProviderConfig copyWith(void Function(LLMProviderConfig) updates) =>
      super.copyWith((message) => updates(message as LLMProviderConfig))
          as LLMProviderConfig;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LLMProviderConfig() / LLMProviderConfig.new instead')
  static LLMProviderConfig create() => LLMProviderConfig._();
  static $pb.GeneratedMessage $_createMessage() => LLMProviderConfig._();
  @$core.override
  LLMProviderConfig createEmptyInstance() => LLMProviderConfig._();
  @$core.pragma('dart2js:noInline')
  static LLMProviderConfig getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LLMProviderConfig>(
          LLMProviderConfig.$_createMessage);
  static LLMProviderConfig? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get provider => $_getSZ(1);
  @$pb.TagNumber(2)
  set provider($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasProvider() => $_has(1);
  @$pb.TagNumber(2)
  void clearProvider() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get apiKey => $_getSZ(2);
  @$pb.TagNumber(3)
  set apiKey($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasApiKey() => $_has(2);
  @$pb.TagNumber(3)
  void clearApiKey() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get baseUrl => $_getSZ(3);
  @$pb.TagNumber(4)
  set baseUrl($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBaseUrl() => $_has(3);
  @$pb.TagNumber(4)
  void clearBaseUrl() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get isActive => $_getBF(4);
  @$pb.TagNumber(5)
  set isActive($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasIsActive() => $_has(4);
  @$pb.TagNumber(5)
  void clearIsActive() => $_clearField(5);
}

/// LLMModel model.
class LLMModel extends $pb.GeneratedMessage {
  factory LLMModel({
    $core.String? id,
    $core.String? providerId,
    $core.String? modelName,
    $core.String? displayName,
    $core.bool? isActive,
    $1.Timestamp? createdAt,
  }) {
    final result = LLMModel._();
    if (id != null) result.id = id;
    if (providerId != null) result.providerId = providerId;
    if (modelName != null) result.modelName = modelName;
    if (displayName != null) result.displayName = displayName;
    if (isActive != null) result.isActive = isActive;
    if (createdAt != null) result.createdAt = createdAt;
    return result;
  }

  LLMModel._();

  factory LLMModel.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LLMModel()..mergeFromBuffer(data, registry);
  factory LLMModel.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LLMModel()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LLMModel',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: LLMModel.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'providerId')
    ..aOS(3, _omitFieldNames ? '' : 'modelName')
    ..aOS(4, _omitFieldNames ? '' : 'displayName')
    ..aOB(5, _omitFieldNames ? '' : 'isActive')
    ..aOM<$1.Timestamp>(6, _omitFieldNames ? '' : 'createdAt',
        subBuilder: $1.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LLMModel clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LLMModel copyWith(void Function(LLMModel) updates) =>
      super.copyWith((message) => updates(message as LLMModel)) as LLMModel;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LLMModel() / LLMModel.new instead')
  static LLMModel create() => LLMModel._();
  static $pb.GeneratedMessage $_createMessage() => LLMModel._();
  @$core.override
  LLMModel createEmptyInstance() => LLMModel._();
  @$core.pragma('dart2js:noInline')
  static LLMModel getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LLMModel>(LLMModel.$_createMessage);
  static LLMModel? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get providerId => $_getSZ(1);
  @$pb.TagNumber(2)
  set providerId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasProviderId() => $_has(1);
  @$pb.TagNumber(2)
  void clearProviderId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get modelName => $_getSZ(2);
  @$pb.TagNumber(3)
  set modelName($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasModelName() => $_has(2);
  @$pb.TagNumber(3)
  void clearModelName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get displayName => $_getSZ(3);
  @$pb.TagNumber(4)
  set displayName($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDisplayName() => $_has(3);
  @$pb.TagNumber(4)
  void clearDisplayName() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get isActive => $_getBF(4);
  @$pb.TagNumber(5)
  set isActive($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasIsActive() => $_has(4);
  @$pb.TagNumber(5)
  void clearIsActive() => $_clearField(5);

  @$pb.TagNumber(6)
  $1.Timestamp get createdAt => $_getN(5);
  @$pb.TagNumber(6)
  set createdAt($1.Timestamp value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasCreatedAt() => $_has(5);
  @$pb.TagNumber(6)
  void clearCreatedAt() => $_clearField(6);
  @$pb.TagNumber(6)
  $1.Timestamp ensureCreatedAt() => $_ensure(5);
}

/// LLMCallTelemetry model.
class LLMCallTelemetry extends $pb.GeneratedMessage {
  factory LLMCallTelemetry({
    $core.String? id,
    $core.String? sessionId,
    $core.String? model,
    $core.int? promptTokens,
    $core.int? completionTokens,
    $core.int? totalTokens,
    $fixnum.Int64? durationMs,
    $1.Timestamp? createdAt,
  }) {
    final result = LLMCallTelemetry._();
    if (id != null) result.id = id;
    if (sessionId != null) result.sessionId = sessionId;
    if (model != null) result.model = model;
    if (promptTokens != null) result.promptTokens = promptTokens;
    if (completionTokens != null) result.completionTokens = completionTokens;
    if (totalTokens != null) result.totalTokens = totalTokens;
    if (durationMs != null) result.durationMs = durationMs;
    if (createdAt != null) result.createdAt = createdAt;
    return result;
  }

  LLMCallTelemetry._();

  factory LLMCallTelemetry.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LLMCallTelemetry()..mergeFromBuffer(data, registry);
  factory LLMCallTelemetry.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LLMCallTelemetry()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LLMCallTelemetry',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: LLMCallTelemetry.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'sessionId')
    ..aOS(3, _omitFieldNames ? '' : 'model')
    ..aI(4, _omitFieldNames ? '' : 'promptTokens')
    ..aI(5, _omitFieldNames ? '' : 'completionTokens')
    ..aI(6, _omitFieldNames ? '' : 'totalTokens')
    ..aInt64(7, _omitFieldNames ? '' : 'durationMs')
    ..aOM<$1.Timestamp>(8, _omitFieldNames ? '' : 'createdAt',
        subBuilder: $1.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LLMCallTelemetry clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LLMCallTelemetry copyWith(void Function(LLMCallTelemetry) updates) =>
      super.copyWith((message) => updates(message as LLMCallTelemetry))
          as LLMCallTelemetry;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LLMCallTelemetry() / LLMCallTelemetry.new instead')
  static LLMCallTelemetry create() => LLMCallTelemetry._();
  static $pb.GeneratedMessage $_createMessage() => LLMCallTelemetry._();
  @$core.override
  LLMCallTelemetry createEmptyInstance() => LLMCallTelemetry._();
  @$core.pragma('dart2js:noInline')
  static LLMCallTelemetry getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LLMCallTelemetry>(
          LLMCallTelemetry.$_createMessage);
  static LLMCallTelemetry? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get sessionId => $_getSZ(1);
  @$pb.TagNumber(2)
  set sessionId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSessionId() => $_has(1);
  @$pb.TagNumber(2)
  void clearSessionId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get model => $_getSZ(2);
  @$pb.TagNumber(3)
  set model($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasModel() => $_has(2);
  @$pb.TagNumber(3)
  void clearModel() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get promptTokens => $_getIZ(3);
  @$pb.TagNumber(4)
  set promptTokens($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPromptTokens() => $_has(3);
  @$pb.TagNumber(4)
  void clearPromptTokens() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get completionTokens => $_getIZ(4);
  @$pb.TagNumber(5)
  set completionTokens($core.int value) => $_setSignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCompletionTokens() => $_has(4);
  @$pb.TagNumber(5)
  void clearCompletionTokens() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get totalTokens => $_getIZ(5);
  @$pb.TagNumber(6)
  set totalTokens($core.int value) => $_setSignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTotalTokens() => $_has(5);
  @$pb.TagNumber(6)
  void clearTotalTokens() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get durationMs => $_getI64(6);
  @$pb.TagNumber(7)
  set durationMs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDurationMs() => $_has(6);
  @$pb.TagNumber(7)
  void clearDurationMs() => $_clearField(7);

  @$pb.TagNumber(8)
  $1.Timestamp get createdAt => $_getN(7);
  @$pb.TagNumber(8)
  set createdAt($1.Timestamp value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasCreatedAt() => $_has(7);
  @$pb.TagNumber(8)
  void clearCreatedAt() => $_clearField(8);
  @$pb.TagNumber(8)
  $1.Timestamp ensureCreatedAt() => $_ensure(7);
}

/// ToolCallTelemetry model.
class ToolCallTelemetry extends $pb.GeneratedMessage {
  factory ToolCallTelemetry({
    $core.String? id,
    $core.String? sessionId,
    $core.String? llmCallId,
    $core.String? toolName,
    $core.String? arguments,
    $core.String? status,
    $fixnum.Int64? durationMs,
    $1.Timestamp? createdAt,
  }) {
    final result = ToolCallTelemetry._();
    if (id != null) result.id = id;
    if (sessionId != null) result.sessionId = sessionId;
    if (llmCallId != null) result.llmCallId = llmCallId;
    if (toolName != null) result.toolName = toolName;
    if (arguments != null) result.arguments = arguments;
    if (status != null) result.status = status;
    if (durationMs != null) result.durationMs = durationMs;
    if (createdAt != null) result.createdAt = createdAt;
    return result;
  }

  ToolCallTelemetry._();

  factory ToolCallTelemetry.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolCallTelemetry()..mergeFromBuffer(data, registry);
  factory ToolCallTelemetry.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolCallTelemetry()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ToolCallTelemetry',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ToolCallTelemetry.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'sessionId')
    ..aOS(3, _omitFieldNames ? '' : 'llmCallId')
    ..aOS(4, _omitFieldNames ? '' : 'toolName')
    ..aOS(5, _omitFieldNames ? '' : 'arguments')
    ..aOS(6, _omitFieldNames ? '' : 'status')
    ..aInt64(7, _omitFieldNames ? '' : 'durationMs')
    ..aOM<$1.Timestamp>(8, _omitFieldNames ? '' : 'createdAt',
        subBuilder: $1.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolCallTelemetry clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolCallTelemetry copyWith(void Function(ToolCallTelemetry) updates) =>
      super.copyWith((message) => updates(message as ToolCallTelemetry))
          as ToolCallTelemetry;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ToolCallTelemetry() / ToolCallTelemetry.new instead')
  static ToolCallTelemetry create() => ToolCallTelemetry._();
  static $pb.GeneratedMessage $_createMessage() => ToolCallTelemetry._();
  @$core.override
  ToolCallTelemetry createEmptyInstance() => ToolCallTelemetry._();
  @$core.pragma('dart2js:noInline')
  static ToolCallTelemetry getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ToolCallTelemetry>(
          ToolCallTelemetry.$_createMessage);
  static ToolCallTelemetry? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get sessionId => $_getSZ(1);
  @$pb.TagNumber(2)
  set sessionId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSessionId() => $_has(1);
  @$pb.TagNumber(2)
  void clearSessionId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get llmCallId => $_getSZ(2);
  @$pb.TagNumber(3)
  set llmCallId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLlmCallId() => $_has(2);
  @$pb.TagNumber(3)
  void clearLlmCallId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get toolName => $_getSZ(3);
  @$pb.TagNumber(4)
  set toolName($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasToolName() => $_has(3);
  @$pb.TagNumber(4)
  void clearToolName() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get arguments => $_getSZ(4);
  @$pb.TagNumber(5)
  set arguments($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasArguments() => $_has(4);
  @$pb.TagNumber(5)
  void clearArguments() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get status => $_getSZ(5);
  @$pb.TagNumber(6)
  set status($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasStatus() => $_has(5);
  @$pb.TagNumber(6)
  void clearStatus() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get durationMs => $_getI64(6);
  @$pb.TagNumber(7)
  set durationMs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDurationMs() => $_has(6);
  @$pb.TagNumber(7)
  void clearDurationMs() => $_clearField(7);

  @$pb.TagNumber(8)
  $1.Timestamp get createdAt => $_getN(7);
  @$pb.TagNumber(8)
  set createdAt($1.Timestamp value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasCreatedAt() => $_has(7);
  @$pb.TagNumber(8)
  void clearCreatedAt() => $_clearField(8);
  @$pb.TagNumber(8)
  $1.Timestamp ensureCreatedAt() => $_ensure(7);
}

/// Request and Response payloads
class CreateSessionRequest extends $pb.GeneratedMessage {
  factory CreateSessionRequest({
    $core.String? title,
    $core.String? systemPromptOverride,
  }) {
    final result = CreateSessionRequest._();
    if (title != null) result.title = title;
    if (systemPromptOverride != null)
      result.systemPromptOverride = systemPromptOverride;
    return result;
  }

  CreateSessionRequest._();

  factory CreateSessionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateSessionRequest()..mergeFromBuffer(data, registry);
  factory CreateSessionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateSessionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateSessionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: CreateSessionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'title')
    ..aOS(2, _omitFieldNames ? '' : 'systemPromptOverride')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateSessionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateSessionRequest copyWith(void Function(CreateSessionRequest) updates) =>
      super.copyWith((message) => updates(message as CreateSessionRequest))
          as CreateSessionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CreateSessionRequest() / CreateSessionRequest.new instead')
  static CreateSessionRequest create() => CreateSessionRequest._();
  static $pb.GeneratedMessage $_createMessage() => CreateSessionRequest._();
  @$core.override
  CreateSessionRequest createEmptyInstance() => CreateSessionRequest._();
  @$core.pragma('dart2js:noInline')
  static CreateSessionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateSessionRequest>(
          CreateSessionRequest.$_createMessage);
  static CreateSessionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get title => $_getSZ(0);
  @$pb.TagNumber(1)
  set title($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTitle() => $_has(0);
  @$pb.TagNumber(1)
  void clearTitle() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get systemPromptOverride => $_getSZ(1);
  @$pb.TagNumber(2)
  set systemPromptOverride($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSystemPromptOverride() => $_has(1);
  @$pb.TagNumber(2)
  void clearSystemPromptOverride() => $_clearField(2);
}

class CreateSessionResponse extends $pb.GeneratedMessage {
  factory CreateSessionResponse({
    ChatSession? session,
  }) {
    final result = CreateSessionResponse._();
    if (session != null) result.session = session;
    return result;
  }

  CreateSessionResponse._();

  factory CreateSessionResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateSessionResponse()..mergeFromBuffer(data, registry);
  factory CreateSessionResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateSessionResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateSessionResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: CreateSessionResponse.$_createMessage)
    ..aOM<ChatSession>(1, _omitFieldNames ? '' : 'session',
        subBuilder: ChatSession.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateSessionResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateSessionResponse copyWith(
          void Function(CreateSessionResponse) updates) =>
      super.copyWith((message) => updates(message as CreateSessionResponse))
          as CreateSessionResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CreateSessionResponse() / CreateSessionResponse.new instead')
  static CreateSessionResponse create() => CreateSessionResponse._();
  static $pb.GeneratedMessage $_createMessage() => CreateSessionResponse._();
  @$core.override
  CreateSessionResponse createEmptyInstance() => CreateSessionResponse._();
  @$core.pragma('dart2js:noInline')
  static CreateSessionResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateSessionResponse>(
          CreateSessionResponse.$_createMessage);
  static CreateSessionResponse? _defaultInstance;

  @$pb.TagNumber(1)
  ChatSession get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(ChatSession value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  ChatSession ensureSession() => $_ensure(0);
}

class GetSessionRequest extends $pb.GeneratedMessage {
  factory GetSessionRequest({
    $core.String? id,
  }) {
    final result = GetSessionRequest._();
    if (id != null) result.id = id;
    return result;
  }

  GetSessionRequest._();

  factory GetSessionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetSessionRequest()..mergeFromBuffer(data, registry);
  factory GetSessionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetSessionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetSessionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: GetSessionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetSessionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetSessionRequest copyWith(void Function(GetSessionRequest) updates) =>
      super.copyWith((message) => updates(message as GetSessionRequest))
          as GetSessionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetSessionRequest() / GetSessionRequest.new instead')
  static GetSessionRequest create() => GetSessionRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetSessionRequest._();
  @$core.override
  GetSessionRequest createEmptyInstance() => GetSessionRequest._();
  @$core.pragma('dart2js:noInline')
  static GetSessionRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetSessionRequest>(
          GetSessionRequest.$_createMessage);
  static GetSessionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class GetSessionResponse extends $pb.GeneratedMessage {
  factory GetSessionResponse({
    ChatSession? session,
  }) {
    final result = GetSessionResponse._();
    if (session != null) result.session = session;
    return result;
  }

  GetSessionResponse._();

  factory GetSessionResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetSessionResponse()..mergeFromBuffer(data, registry);
  factory GetSessionResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetSessionResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetSessionResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: GetSessionResponse.$_createMessage)
    ..aOM<ChatSession>(1, _omitFieldNames ? '' : 'session',
        subBuilder: ChatSession.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetSessionResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetSessionResponse copyWith(void Function(GetSessionResponse) updates) =>
      super.copyWith((message) => updates(message as GetSessionResponse))
          as GetSessionResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetSessionResponse() / GetSessionResponse.new instead')
  static GetSessionResponse create() => GetSessionResponse._();
  static $pb.GeneratedMessage $_createMessage() => GetSessionResponse._();
  @$core.override
  GetSessionResponse createEmptyInstance() => GetSessionResponse._();
  @$core.pragma('dart2js:noInline')
  static GetSessionResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetSessionResponse>(
          GetSessionResponse.$_createMessage);
  static GetSessionResponse? _defaultInstance;

  @$pb.TagNumber(1)
  ChatSession get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(ChatSession value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  ChatSession ensureSession() => $_ensure(0);
}

class ListSessionsResponse extends $pb.GeneratedMessage {
  factory ListSessionsResponse({
    $core.Iterable<ChatSession>? sessions,
  }) {
    final result = ListSessionsResponse._();
    if (sessions != null) result.sessions.addAll(sessions);
    return result;
  }

  ListSessionsResponse._();

  factory ListSessionsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListSessionsResponse()..mergeFromBuffer(data, registry);
  factory ListSessionsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListSessionsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListSessionsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ListSessionsResponse.$_createMessage)
    ..pPM<ChatSession>(1, _omitFieldNames ? '' : 'sessions',
        subBuilder: ChatSession.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListSessionsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListSessionsResponse copyWith(void Function(ListSessionsResponse) updates) =>
      super.copyWith((message) => updates(message as ListSessionsResponse))
          as ListSessionsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListSessionsResponse() / ListSessionsResponse.new instead')
  static ListSessionsResponse create() => ListSessionsResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListSessionsResponse._();
  @$core.override
  ListSessionsResponse createEmptyInstance() => ListSessionsResponse._();
  @$core.pragma('dart2js:noInline')
  static ListSessionsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListSessionsResponse>(
          ListSessionsResponse.$_createMessage);
  static ListSessionsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<ChatSession> get sessions => $_getList(0);
}

class DeleteSessionRequest extends $pb.GeneratedMessage {
  factory DeleteSessionRequest({
    $core.String? id,
  }) {
    final result = DeleteSessionRequest._();
    if (id != null) result.id = id;
    return result;
  }

  DeleteSessionRequest._();

  factory DeleteSessionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteSessionRequest()..mergeFromBuffer(data, registry);
  factory DeleteSessionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteSessionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteSessionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: DeleteSessionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteSessionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteSessionRequest copyWith(void Function(DeleteSessionRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteSessionRequest))
          as DeleteSessionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteSessionRequest() / DeleteSessionRequest.new instead')
  static DeleteSessionRequest create() => DeleteSessionRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteSessionRequest._();
  @$core.override
  DeleteSessionRequest createEmptyInstance() => DeleteSessionRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteSessionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteSessionRequest>(
          DeleteSessionRequest.$_createMessage);
  static DeleteSessionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class UpdateSessionTitleRequest extends $pb.GeneratedMessage {
  factory UpdateSessionTitleRequest({
    $core.String? sessionId,
    $core.String? title,
  }) {
    final result = UpdateSessionTitleRequest._();
    if (sessionId != null) result.sessionId = sessionId;
    if (title != null) result.title = title;
    return result;
  }

  UpdateSessionTitleRequest._();

  factory UpdateSessionTitleRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateSessionTitleRequest()..mergeFromBuffer(data, registry);
  factory UpdateSessionTitleRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateSessionTitleRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateSessionTitleRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: UpdateSessionTitleRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionId')
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateSessionTitleRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateSessionTitleRequest copyWith(
          void Function(UpdateSessionTitleRequest) updates) =>
      super.copyWith((message) => updates(message as UpdateSessionTitleRequest))
          as UpdateSessionTitleRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpdateSessionTitleRequest() / UpdateSessionTitleRequest.new instead')
  static UpdateSessionTitleRequest create() => UpdateSessionTitleRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      UpdateSessionTitleRequest._();
  @$core.override
  UpdateSessionTitleRequest createEmptyInstance() =>
      UpdateSessionTitleRequest._();
  @$core.pragma('dart2js:noInline')
  static UpdateSessionTitleRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpdateSessionTitleRequest>(
          UpdateSessionTitleRequest.$_createMessage);
  static UpdateSessionTitleRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionId => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionId() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);
}

class GetSessionMessagesRequest extends $pb.GeneratedMessage {
  factory GetSessionMessagesRequest({
    $core.String? sessionId,
  }) {
    final result = GetSessionMessagesRequest._();
    if (sessionId != null) result.sessionId = sessionId;
    return result;
  }

  GetSessionMessagesRequest._();

  factory GetSessionMessagesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetSessionMessagesRequest()..mergeFromBuffer(data, registry);
  factory GetSessionMessagesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetSessionMessagesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetSessionMessagesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: GetSessionMessagesRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetSessionMessagesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetSessionMessagesRequest copyWith(
          void Function(GetSessionMessagesRequest) updates) =>
      super.copyWith((message) => updates(message as GetSessionMessagesRequest))
          as GetSessionMessagesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetSessionMessagesRequest() / GetSessionMessagesRequest.new instead')
  static GetSessionMessagesRequest create() => GetSessionMessagesRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetSessionMessagesRequest._();
  @$core.override
  GetSessionMessagesRequest createEmptyInstance() =>
      GetSessionMessagesRequest._();
  @$core.pragma('dart2js:noInline')
  static GetSessionMessagesRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetSessionMessagesRequest>(
          GetSessionMessagesRequest.$_createMessage);
  static GetSessionMessagesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionId => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionId() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionId() => $_clearField(1);
}

class GetSessionMessagesResponse extends $pb.GeneratedMessage {
  factory GetSessionMessagesResponse({
    $core.Iterable<Message>? messages,
  }) {
    final result = GetSessionMessagesResponse._();
    if (messages != null) result.messages.addAll(messages);
    return result;
  }

  GetSessionMessagesResponse._();

  factory GetSessionMessagesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetSessionMessagesResponse()..mergeFromBuffer(data, registry);
  factory GetSessionMessagesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetSessionMessagesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetSessionMessagesResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: GetSessionMessagesResponse.$_createMessage)
    ..pPM<Message>(1, _omitFieldNames ? '' : 'messages',
        subBuilder: Message.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetSessionMessagesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetSessionMessagesResponse copyWith(
          void Function(GetSessionMessagesResponse) updates) =>
      super.copyWith(
              (message) => updates(message as GetSessionMessagesResponse))
          as GetSessionMessagesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetSessionMessagesResponse() / GetSessionMessagesResponse.new instead')
  static GetSessionMessagesResponse create() => GetSessionMessagesResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetSessionMessagesResponse._();
  @$core.override
  GetSessionMessagesResponse createEmptyInstance() =>
      GetSessionMessagesResponse._();
  @$core.pragma('dart2js:noInline')
  static GetSessionMessagesResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetSessionMessagesResponse>(
          GetSessionMessagesResponse.$_createMessage);
  static GetSessionMessagesResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Message> get messages => $_getList(0);
}

class SaveLLMProviderRequest extends $pb.GeneratedMessage {
  factory SaveLLMProviderRequest({
    LLMProviderConfig? provider,
  }) {
    final result = SaveLLMProviderRequest._();
    if (provider != null) result.provider = provider;
    return result;
  }

  SaveLLMProviderRequest._();

  factory SaveLLMProviderRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SaveLLMProviderRequest()..mergeFromBuffer(data, registry);
  factory SaveLLMProviderRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SaveLLMProviderRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SaveLLMProviderRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: SaveLLMProviderRequest.$_createMessage)
    ..aOM<LLMProviderConfig>(1, _omitFieldNames ? '' : 'provider',
        subBuilder: LLMProviderConfig.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SaveLLMProviderRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SaveLLMProviderRequest copyWith(
          void Function(SaveLLMProviderRequest) updates) =>
      super.copyWith((message) => updates(message as SaveLLMProviderRequest))
          as SaveLLMProviderRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SaveLLMProviderRequest() / SaveLLMProviderRequest.new instead')
  static SaveLLMProviderRequest create() => SaveLLMProviderRequest._();
  static $pb.GeneratedMessage $_createMessage() => SaveLLMProviderRequest._();
  @$core.override
  SaveLLMProviderRequest createEmptyInstance() => SaveLLMProviderRequest._();
  @$core.pragma('dart2js:noInline')
  static SaveLLMProviderRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SaveLLMProviderRequest>(
          SaveLLMProviderRequest.$_createMessage);
  static SaveLLMProviderRequest? _defaultInstance;

  @$pb.TagNumber(1)
  LLMProviderConfig get provider => $_getN(0);
  @$pb.TagNumber(1)
  set provider(LLMProviderConfig value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasProvider() => $_has(0);
  @$pb.TagNumber(1)
  void clearProvider() => $_clearField(1);
  @$pb.TagNumber(1)
  LLMProviderConfig ensureProvider() => $_ensure(0);
}

class ListLLMProvidersResponse extends $pb.GeneratedMessage {
  factory ListLLMProvidersResponse({
    $core.Iterable<LLMProviderConfig>? providers,
  }) {
    final result = ListLLMProvidersResponse._();
    if (providers != null) result.providers.addAll(providers);
    return result;
  }

  ListLLMProvidersResponse._();

  factory ListLLMProvidersResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListLLMProvidersResponse()..mergeFromBuffer(data, registry);
  factory ListLLMProvidersResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListLLMProvidersResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListLLMProvidersResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ListLLMProvidersResponse.$_createMessage)
    ..pPM<LLMProviderConfig>(1, _omitFieldNames ? '' : 'providers',
        subBuilder: LLMProviderConfig.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListLLMProvidersResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListLLMProvidersResponse copyWith(
          void Function(ListLLMProvidersResponse) updates) =>
      super.copyWith((message) => updates(message as ListLLMProvidersResponse))
          as ListLLMProvidersResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListLLMProvidersResponse() / ListLLMProvidersResponse.new instead')
  static ListLLMProvidersResponse create() => ListLLMProvidersResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListLLMProvidersResponse._();
  @$core.override
  ListLLMProvidersResponse createEmptyInstance() =>
      ListLLMProvidersResponse._();
  @$core.pragma('dart2js:noInline')
  static ListLLMProvidersResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListLLMProvidersResponse>(
          ListLLMProvidersResponse.$_createMessage);
  static ListLLMProvidersResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<LLMProviderConfig> get providers => $_getList(0);
}

class DeleteLLMProviderRequest extends $pb.GeneratedMessage {
  factory DeleteLLMProviderRequest({
    $core.String? id,
  }) {
    final result = DeleteLLMProviderRequest._();
    if (id != null) result.id = id;
    return result;
  }

  DeleteLLMProviderRequest._();

  factory DeleteLLMProviderRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteLLMProviderRequest()..mergeFromBuffer(data, registry);
  factory DeleteLLMProviderRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteLLMProviderRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteLLMProviderRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: DeleteLLMProviderRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteLLMProviderRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteLLMProviderRequest copyWith(
          void Function(DeleteLLMProviderRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteLLMProviderRequest))
          as DeleteLLMProviderRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteLLMProviderRequest() / DeleteLLMProviderRequest.new instead')
  static DeleteLLMProviderRequest create() => DeleteLLMProviderRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteLLMProviderRequest._();
  @$core.override
  DeleteLLMProviderRequest createEmptyInstance() =>
      DeleteLLMProviderRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteLLMProviderRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteLLMProviderRequest>(
          DeleteLLMProviderRequest.$_createMessage);
  static DeleteLLMProviderRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class SaveLLMModelRequest extends $pb.GeneratedMessage {
  factory SaveLLMModelRequest({
    LLMModel? model,
  }) {
    final result = SaveLLMModelRequest._();
    if (model != null) result.model = model;
    return result;
  }

  SaveLLMModelRequest._();

  factory SaveLLMModelRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SaveLLMModelRequest()..mergeFromBuffer(data, registry);
  factory SaveLLMModelRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SaveLLMModelRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SaveLLMModelRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: SaveLLMModelRequest.$_createMessage)
    ..aOM<LLMModel>(1, _omitFieldNames ? '' : 'model',
        subBuilder: LLMModel.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SaveLLMModelRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SaveLLMModelRequest copyWith(void Function(SaveLLMModelRequest) updates) =>
      super.copyWith((message) => updates(message as SaveLLMModelRequest))
          as SaveLLMModelRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use SaveLLMModelRequest() / SaveLLMModelRequest.new instead')
  static SaveLLMModelRequest create() => SaveLLMModelRequest._();
  static $pb.GeneratedMessage $_createMessage() => SaveLLMModelRequest._();
  @$core.override
  SaveLLMModelRequest createEmptyInstance() => SaveLLMModelRequest._();
  @$core.pragma('dart2js:noInline')
  static SaveLLMModelRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SaveLLMModelRequest>(
          SaveLLMModelRequest.$_createMessage);
  static SaveLLMModelRequest? _defaultInstance;

  @$pb.TagNumber(1)
  LLMModel get model => $_getN(0);
  @$pb.TagNumber(1)
  set model(LLMModel value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasModel() => $_has(0);
  @$pb.TagNumber(1)
  void clearModel() => $_clearField(1);
  @$pb.TagNumber(1)
  LLMModel ensureModel() => $_ensure(0);
}

class ListLLMModelsRequest extends $pb.GeneratedMessage {
  factory ListLLMModelsRequest({
    $core.String? providerId,
    $core.bool? activeOnly,
  }) {
    final result = ListLLMModelsRequest._();
    if (providerId != null) result.providerId = providerId;
    if (activeOnly != null) result.activeOnly = activeOnly;
    return result;
  }

  ListLLMModelsRequest._();

  factory ListLLMModelsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListLLMModelsRequest()..mergeFromBuffer(data, registry);
  factory ListLLMModelsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListLLMModelsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListLLMModelsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ListLLMModelsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'providerId')
    ..aOB(2, _omitFieldNames ? '' : 'activeOnly')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListLLMModelsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListLLMModelsRequest copyWith(void Function(ListLLMModelsRequest) updates) =>
      super.copyWith((message) => updates(message as ListLLMModelsRequest))
          as ListLLMModelsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListLLMModelsRequest() / ListLLMModelsRequest.new instead')
  static ListLLMModelsRequest create() => ListLLMModelsRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListLLMModelsRequest._();
  @$core.override
  ListLLMModelsRequest createEmptyInstance() => ListLLMModelsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListLLMModelsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListLLMModelsRequest>(
          ListLLMModelsRequest.$_createMessage);
  static ListLLMModelsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get providerId => $_getSZ(0);
  @$pb.TagNumber(1)
  set providerId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasProviderId() => $_has(0);
  @$pb.TagNumber(1)
  void clearProviderId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get activeOnly => $_getBF(1);
  @$pb.TagNumber(2)
  set activeOnly($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasActiveOnly() => $_has(1);
  @$pb.TagNumber(2)
  void clearActiveOnly() => $_clearField(2);
}

class ListLLMModelsResponse extends $pb.GeneratedMessage {
  factory ListLLMModelsResponse({
    $core.Iterable<LLMModel>? models,
  }) {
    final result = ListLLMModelsResponse._();
    if (models != null) result.models.addAll(models);
    return result;
  }

  ListLLMModelsResponse._();

  factory ListLLMModelsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListLLMModelsResponse()..mergeFromBuffer(data, registry);
  factory ListLLMModelsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListLLMModelsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListLLMModelsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ListLLMModelsResponse.$_createMessage)
    ..pPM<LLMModel>(1, _omitFieldNames ? '' : 'models',
        subBuilder: LLMModel.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListLLMModelsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListLLMModelsResponse copyWith(
          void Function(ListLLMModelsResponse) updates) =>
      super.copyWith((message) => updates(message as ListLLMModelsResponse))
          as ListLLMModelsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListLLMModelsResponse() / ListLLMModelsResponse.new instead')
  static ListLLMModelsResponse create() => ListLLMModelsResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListLLMModelsResponse._();
  @$core.override
  ListLLMModelsResponse createEmptyInstance() => ListLLMModelsResponse._();
  @$core.pragma('dart2js:noInline')
  static ListLLMModelsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListLLMModelsResponse>(
          ListLLMModelsResponse.$_createMessage);
  static ListLLMModelsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<LLMModel> get models => $_getList(0);
}

class DeleteLLMModelRequest extends $pb.GeneratedMessage {
  factory DeleteLLMModelRequest({
    $core.String? id,
  }) {
    final result = DeleteLLMModelRequest._();
    if (id != null) result.id = id;
    return result;
  }

  DeleteLLMModelRequest._();

  factory DeleteLLMModelRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteLLMModelRequest()..mergeFromBuffer(data, registry);
  factory DeleteLLMModelRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteLLMModelRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteLLMModelRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: DeleteLLMModelRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteLLMModelRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteLLMModelRequest copyWith(
          void Function(DeleteLLMModelRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteLLMModelRequest))
          as DeleteLLMModelRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteLLMModelRequest() / DeleteLLMModelRequest.new instead')
  static DeleteLLMModelRequest create() => DeleteLLMModelRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteLLMModelRequest._();
  @$core.override
  DeleteLLMModelRequest createEmptyInstance() => DeleteLLMModelRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteLLMModelRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteLLMModelRequest>(
          DeleteLLMModelRequest.$_createMessage);
  static DeleteLLMModelRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class SetLLMModelActiveRequest extends $pb.GeneratedMessage {
  factory SetLLMModelActiveRequest({
    $core.String? id,
    $core.bool? isActive,
  }) {
    final result = SetLLMModelActiveRequest._();
    if (id != null) result.id = id;
    if (isActive != null) result.isActive = isActive;
    return result;
  }

  SetLLMModelActiveRequest._();

  factory SetLLMModelActiveRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetLLMModelActiveRequest()..mergeFromBuffer(data, registry);
  factory SetLLMModelActiveRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetLLMModelActiveRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetLLMModelActiveRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: SetLLMModelActiveRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOB(2, _omitFieldNames ? '' : 'isActive')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetLLMModelActiveRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetLLMModelActiveRequest copyWith(
          void Function(SetLLMModelActiveRequest) updates) =>
      super.copyWith((message) => updates(message as SetLLMModelActiveRequest))
          as SetLLMModelActiveRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetLLMModelActiveRequest() / SetLLMModelActiveRequest.new instead')
  static SetLLMModelActiveRequest create() => SetLLMModelActiveRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetLLMModelActiveRequest._();
  @$core.override
  SetLLMModelActiveRequest createEmptyInstance() =>
      SetLLMModelActiveRequest._();
  @$core.pragma('dart2js:noInline')
  static SetLLMModelActiveRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetLLMModelActiveRequest>(
          SetLLMModelActiveRequest.$_createMessage);
  static SetLLMModelActiveRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get isActive => $_getBF(1);
  @$pb.TagNumber(2)
  set isActive($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasIsActive() => $_has(1);
  @$pb.TagNumber(2)
  void clearIsActive() => $_clearField(2);
}

class SaveMCPServerRequest extends $pb.GeneratedMessage {
  factory SaveMCPServerRequest({
    MCPServer? server,
  }) {
    final result = SaveMCPServerRequest._();
    if (server != null) result.server = server;
    return result;
  }

  SaveMCPServerRequest._();

  factory SaveMCPServerRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SaveMCPServerRequest()..mergeFromBuffer(data, registry);
  factory SaveMCPServerRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SaveMCPServerRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SaveMCPServerRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: SaveMCPServerRequest.$_createMessage)
    ..aOM<MCPServer>(1, _omitFieldNames ? '' : 'server',
        subBuilder: MCPServer.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SaveMCPServerRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SaveMCPServerRequest copyWith(void Function(SaveMCPServerRequest) updates) =>
      super.copyWith((message) => updates(message as SaveMCPServerRequest))
          as SaveMCPServerRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SaveMCPServerRequest() / SaveMCPServerRequest.new instead')
  static SaveMCPServerRequest create() => SaveMCPServerRequest._();
  static $pb.GeneratedMessage $_createMessage() => SaveMCPServerRequest._();
  @$core.override
  SaveMCPServerRequest createEmptyInstance() => SaveMCPServerRequest._();
  @$core.pragma('dart2js:noInline')
  static SaveMCPServerRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SaveMCPServerRequest>(
          SaveMCPServerRequest.$_createMessage);
  static SaveMCPServerRequest? _defaultInstance;

  @$pb.TagNumber(1)
  MCPServer get server => $_getN(0);
  @$pb.TagNumber(1)
  set server(MCPServer value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasServer() => $_has(0);
  @$pb.TagNumber(1)
  void clearServer() => $_clearField(1);
  @$pb.TagNumber(1)
  MCPServer ensureServer() => $_ensure(0);
}

class ListMCPServersResponse extends $pb.GeneratedMessage {
  factory ListMCPServersResponse({
    $core.Iterable<MCPServer>? servers,
  }) {
    final result = ListMCPServersResponse._();
    if (servers != null) result.servers.addAll(servers);
    return result;
  }

  ListMCPServersResponse._();

  factory ListMCPServersResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListMCPServersResponse()..mergeFromBuffer(data, registry);
  factory ListMCPServersResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListMCPServersResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListMCPServersResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ListMCPServersResponse.$_createMessage)
    ..pPM<MCPServer>(1, _omitFieldNames ? '' : 'servers',
        subBuilder: MCPServer.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListMCPServersResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListMCPServersResponse copyWith(
          void Function(ListMCPServersResponse) updates) =>
      super.copyWith((message) => updates(message as ListMCPServersResponse))
          as ListMCPServersResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListMCPServersResponse() / ListMCPServersResponse.new instead')
  static ListMCPServersResponse create() => ListMCPServersResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListMCPServersResponse._();
  @$core.override
  ListMCPServersResponse createEmptyInstance() => ListMCPServersResponse._();
  @$core.pragma('dart2js:noInline')
  static ListMCPServersResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListMCPServersResponse>(
          ListMCPServersResponse.$_createMessage);
  static ListMCPServersResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<MCPServer> get servers => $_getList(0);
}

class DeleteMCPServerRequest extends $pb.GeneratedMessage {
  factory DeleteMCPServerRequest({
    $core.String? name,
  }) {
    final result = DeleteMCPServerRequest._();
    if (name != null) result.name = name;
    return result;
  }

  DeleteMCPServerRequest._();

  factory DeleteMCPServerRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteMCPServerRequest()..mergeFromBuffer(data, registry);
  factory DeleteMCPServerRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteMCPServerRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteMCPServerRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: DeleteMCPServerRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteMCPServerRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteMCPServerRequest copyWith(
          void Function(DeleteMCPServerRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteMCPServerRequest))
          as DeleteMCPServerRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteMCPServerRequest() / DeleteMCPServerRequest.new instead')
  static DeleteMCPServerRequest create() => DeleteMCPServerRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteMCPServerRequest._();
  @$core.override
  DeleteMCPServerRequest createEmptyInstance() => DeleteMCPServerRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteMCPServerRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteMCPServerRequest>(
          DeleteMCPServerRequest.$_createMessage);
  static DeleteMCPServerRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);
}

class GetLLMCallsRequest extends $pb.GeneratedMessage {
  factory GetLLMCallsRequest({
    $core.String? sessionId,
  }) {
    final result = GetLLMCallsRequest._();
    if (sessionId != null) result.sessionId = sessionId;
    return result;
  }

  GetLLMCallsRequest._();

  factory GetLLMCallsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetLLMCallsRequest()..mergeFromBuffer(data, registry);
  factory GetLLMCallsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetLLMCallsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetLLMCallsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: GetLLMCallsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetLLMCallsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetLLMCallsRequest copyWith(void Function(GetLLMCallsRequest) updates) =>
      super.copyWith((message) => updates(message as GetLLMCallsRequest))
          as GetLLMCallsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetLLMCallsRequest() / GetLLMCallsRequest.new instead')
  static GetLLMCallsRequest create() => GetLLMCallsRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetLLMCallsRequest._();
  @$core.override
  GetLLMCallsRequest createEmptyInstance() => GetLLMCallsRequest._();
  @$core.pragma('dart2js:noInline')
  static GetLLMCallsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetLLMCallsRequest>(
          GetLLMCallsRequest.$_createMessage);
  static GetLLMCallsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionId => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionId() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionId() => $_clearField(1);
}

class GetLLMCallsResponse extends $pb.GeneratedMessage {
  factory GetLLMCallsResponse({
    $core.Iterable<LLMCallTelemetry>? calls,
  }) {
    final result = GetLLMCallsResponse._();
    if (calls != null) result.calls.addAll(calls);
    return result;
  }

  GetLLMCallsResponse._();

  factory GetLLMCallsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetLLMCallsResponse()..mergeFromBuffer(data, registry);
  factory GetLLMCallsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetLLMCallsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetLLMCallsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: GetLLMCallsResponse.$_createMessage)
    ..pPM<LLMCallTelemetry>(1, _omitFieldNames ? '' : 'calls',
        subBuilder: LLMCallTelemetry.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetLLMCallsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetLLMCallsResponse copyWith(void Function(GetLLMCallsResponse) updates) =>
      super.copyWith((message) => updates(message as GetLLMCallsResponse))
          as GetLLMCallsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use GetLLMCallsResponse() / GetLLMCallsResponse.new instead')
  static GetLLMCallsResponse create() => GetLLMCallsResponse._();
  static $pb.GeneratedMessage $_createMessage() => GetLLMCallsResponse._();
  @$core.override
  GetLLMCallsResponse createEmptyInstance() => GetLLMCallsResponse._();
  @$core.pragma('dart2js:noInline')
  static GetLLMCallsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetLLMCallsResponse>(
          GetLLMCallsResponse.$_createMessage);
  static GetLLMCallsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<LLMCallTelemetry> get calls => $_getList(0);
}

class GetToolCallsRequest extends $pb.GeneratedMessage {
  factory GetToolCallsRequest({
    $core.String? sessionId,
  }) {
    final result = GetToolCallsRequest._();
    if (sessionId != null) result.sessionId = sessionId;
    return result;
  }

  GetToolCallsRequest._();

  factory GetToolCallsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetToolCallsRequest()..mergeFromBuffer(data, registry);
  factory GetToolCallsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetToolCallsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetToolCallsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: GetToolCallsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetToolCallsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetToolCallsRequest copyWith(void Function(GetToolCallsRequest) updates) =>
      super.copyWith((message) => updates(message as GetToolCallsRequest))
          as GetToolCallsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use GetToolCallsRequest() / GetToolCallsRequest.new instead')
  static GetToolCallsRequest create() => GetToolCallsRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetToolCallsRequest._();
  @$core.override
  GetToolCallsRequest createEmptyInstance() => GetToolCallsRequest._();
  @$core.pragma('dart2js:noInline')
  static GetToolCallsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetToolCallsRequest>(
          GetToolCallsRequest.$_createMessage);
  static GetToolCallsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionId => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionId() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionId() => $_clearField(1);
}

class GetToolCallsResponse extends $pb.GeneratedMessage {
  factory GetToolCallsResponse({
    $core.Iterable<ToolCallTelemetry>? calls,
  }) {
    final result = GetToolCallsResponse._();
    if (calls != null) result.calls.addAll(calls);
    return result;
  }

  GetToolCallsResponse._();

  factory GetToolCallsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetToolCallsResponse()..mergeFromBuffer(data, registry);
  factory GetToolCallsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetToolCallsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetToolCallsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: GetToolCallsResponse.$_createMessage)
    ..pPM<ToolCallTelemetry>(1, _omitFieldNames ? '' : 'calls',
        subBuilder: ToolCallTelemetry.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetToolCallsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetToolCallsResponse copyWith(void Function(GetToolCallsResponse) updates) =>
      super.copyWith((message) => updates(message as GetToolCallsResponse))
          as GetToolCallsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetToolCallsResponse() / GetToolCallsResponse.new instead')
  static GetToolCallsResponse create() => GetToolCallsResponse._();
  static $pb.GeneratedMessage $_createMessage() => GetToolCallsResponse._();
  @$core.override
  GetToolCallsResponse createEmptyInstance() => GetToolCallsResponse._();
  @$core.pragma('dart2js:noInline')
  static GetToolCallsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetToolCallsResponse>(
          GetToolCallsResponse.$_createMessage);
  static GetToolCallsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<ToolCallTelemetry> get calls => $_getList(0);
}

/// Workflow requests
class ToolDefinition extends $pb.GeneratedMessage {
  factory ToolDefinition({
    $core.String? name,
    $core.String? description,
    $core.String? inputSchema,
  }) {
    final result = ToolDefinition._();
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (inputSchema != null) result.inputSchema = inputSchema;
    return result;
  }

  ToolDefinition._();

  factory ToolDefinition.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolDefinition()..mergeFromBuffer(data, registry);
  factory ToolDefinition.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolDefinition()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ToolDefinition',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ToolDefinition.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'description')
    ..aOS(3, _omitFieldNames ? '' : 'inputSchema')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolDefinition clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolDefinition copyWith(void Function(ToolDefinition) updates) =>
      super.copyWith((message) => updates(message as ToolDefinition))
          as ToolDefinition;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ToolDefinition() / ToolDefinition.new instead')
  static ToolDefinition create() => ToolDefinition._();
  static $pb.GeneratedMessage $_createMessage() => ToolDefinition._();
  @$core.override
  ToolDefinition createEmptyInstance() => ToolDefinition._();
  @$core.pragma('dart2js:noInline')
  static ToolDefinition getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ToolDefinition>(
          ToolDefinition.$_createMessage);
  static ToolDefinition? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get description => $_getSZ(1);
  @$pb.TagNumber(2)
  set description($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDescription() => $_has(1);
  @$pb.TagNumber(2)
  void clearDescription() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get inputSchema => $_getSZ(2);
  @$pb.TagNumber(3)
  set inputSchema($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasInputSchema() => $_has(2);
  @$pb.TagNumber(3)
  void clearInputSchema() => $_clearField(3);
}

class Agent extends $pb.GeneratedMessage {
  factory Agent({
    $core.String? id,
    $core.String? name,
    $core.String? systemInstructions,
    $core.Iterable<ToolDefinition>? allowedTools,
  }) {
    final result = Agent._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (systemInstructions != null)
      result.systemInstructions = systemInstructions;
    if (allowedTools != null) result.allowedTools.addAll(allowedTools);
    return result;
  }

  Agent._();

  factory Agent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Agent()..mergeFromBuffer(data, registry);
  factory Agent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Agent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Agent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: Agent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'systemInstructions')
    ..pPM<ToolDefinition>(4, _omitFieldNames ? '' : 'allowedTools',
        subBuilder: ToolDefinition.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Agent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Agent copyWith(void Function(Agent) updates) =>
      super.copyWith((message) => updates(message as Agent)) as Agent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Agent() / Agent.new instead')
  static Agent create() => Agent._();
  static $pb.GeneratedMessage $_createMessage() => Agent._();
  @$core.override
  Agent createEmptyInstance() => Agent._();
  @$core.pragma('dart2js:noInline')
  static Agent getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Agent>(Agent.$_createMessage);
  static Agent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get systemInstructions => $_getSZ(2);
  @$pb.TagNumber(3)
  set systemInstructions($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSystemInstructions() => $_has(2);
  @$pb.TagNumber(3)
  void clearSystemInstructions() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<ToolDefinition> get allowedTools => $_getList(3);
}

class WorkflowRequest extends $pb.GeneratedMessage {
  factory WorkflowRequest({
    $core.String? sessionId,
    Agent? agent,
    $core.String? modelOverride,
    $core.String? userPrompt,
  }) {
    final result = WorkflowRequest._();
    if (sessionId != null) result.sessionId = sessionId;
    if (agent != null) result.agent = agent;
    if (modelOverride != null) result.modelOverride = modelOverride;
    if (userPrompt != null) result.userPrompt = userPrompt;
    return result;
  }

  WorkflowRequest._();

  factory WorkflowRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WorkflowRequest()..mergeFromBuffer(data, registry);
  factory WorkflowRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WorkflowRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WorkflowRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: WorkflowRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionId')
    ..aOM<Agent>(2, _omitFieldNames ? '' : 'agent',
        subBuilder: Agent.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'modelOverride')
    ..aOS(4, _omitFieldNames ? '' : 'userPrompt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WorkflowRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WorkflowRequest copyWith(void Function(WorkflowRequest) updates) =>
      super.copyWith((message) => updates(message as WorkflowRequest))
          as WorkflowRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use WorkflowRequest() / WorkflowRequest.new instead')
  static WorkflowRequest create() => WorkflowRequest._();
  static $pb.GeneratedMessage $_createMessage() => WorkflowRequest._();
  @$core.override
  WorkflowRequest createEmptyInstance() => WorkflowRequest._();
  @$core.pragma('dart2js:noInline')
  static WorkflowRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WorkflowRequest>(
          WorkflowRequest.$_createMessage);
  static WorkflowRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionId => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionId() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionId() => $_clearField(1);

  @$pb.TagNumber(2)
  Agent get agent => $_getN(1);
  @$pb.TagNumber(2)
  set agent(Agent value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasAgent() => $_has(1);
  @$pb.TagNumber(2)
  void clearAgent() => $_clearField(2);
  @$pb.TagNumber(2)
  Agent ensureAgent() => $_ensure(1);

  @$pb.TagNumber(3)
  $core.String get modelOverride => $_getSZ(2);
  @$pb.TagNumber(3)
  set modelOverride($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasModelOverride() => $_has(2);
  @$pb.TagNumber(3)
  void clearModelOverride() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get userPrompt => $_getSZ(3);
  @$pb.TagNumber(4)
  set userPrompt($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUserPrompt() => $_has(3);
  @$pb.TagNumber(4)
  void clearUserPrompt() => $_clearField(4);
}

enum WorkflowResponse_Event {
  token,
  toolStart,
  toolComplete,
  finalResponse,
  error,
  toolApprovalRequired,
  notSet
}

/// Streaming workflow responses using oneof
class WorkflowResponse extends $pb.GeneratedMessage {
  factory WorkflowResponse({
    $core.String? token,
    ToolStartEvent? toolStart,
    ToolCompleteEvent? toolComplete,
    $core.String? finalResponse,
    $core.String? error,
    ToolApprovalRequiredEvent? toolApprovalRequired,
  }) {
    final result = WorkflowResponse._();
    if (token != null) result.token = token;
    if (toolStart != null) result.toolStart = toolStart;
    if (toolComplete != null) result.toolComplete = toolComplete;
    if (finalResponse != null) result.finalResponse = finalResponse;
    if (error != null) result.error = error;
    if (toolApprovalRequired != null)
      result.toolApprovalRequired = toolApprovalRequired;
    return result;
  }

  WorkflowResponse._();

  factory WorkflowResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WorkflowResponse()..mergeFromBuffer(data, registry);
  factory WorkflowResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WorkflowResponse()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, WorkflowResponse_Event>
      _WorkflowResponse_EventByTag = {
    1: WorkflowResponse_Event.token,
    2: WorkflowResponse_Event.toolStart,
    3: WorkflowResponse_Event.toolComplete,
    4: WorkflowResponse_Event.finalResponse,
    5: WorkflowResponse_Event.error,
    6: WorkflowResponse_Event.toolApprovalRequired,
    0: WorkflowResponse_Event.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WorkflowResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: WorkflowResponse.$_createMessage)
    ..oo(0, [1, 2, 3, 4, 5, 6])
    ..aOS(1, _omitFieldNames ? '' : 'token')
    ..aOM<ToolStartEvent>(2, _omitFieldNames ? '' : 'toolStart',
        subBuilder: ToolStartEvent.$_createMessage)
    ..aOM<ToolCompleteEvent>(3, _omitFieldNames ? '' : 'toolComplete',
        subBuilder: ToolCompleteEvent.$_createMessage)
    ..aOS(4, _omitFieldNames ? '' : 'finalResponse')
    ..aOS(5, _omitFieldNames ? '' : 'error')
    ..aOM<ToolApprovalRequiredEvent>(
        6, _omitFieldNames ? '' : 'toolApprovalRequired',
        subBuilder: ToolApprovalRequiredEvent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WorkflowResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WorkflowResponse copyWith(void Function(WorkflowResponse) updates) =>
      super.copyWith((message) => updates(message as WorkflowResponse))
          as WorkflowResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use WorkflowResponse() / WorkflowResponse.new instead')
  static WorkflowResponse create() => WorkflowResponse._();
  static $pb.GeneratedMessage $_createMessage() => WorkflowResponse._();
  @$core.override
  WorkflowResponse createEmptyInstance() => WorkflowResponse._();
  @$core.pragma('dart2js:noInline')
  static WorkflowResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WorkflowResponse>(
          WorkflowResponse.$_createMessage);
  static WorkflowResponse? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  @$pb.TagNumber(6)
  WorkflowResponse_Event whichEvent() =>
      _WorkflowResponse_EventByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  @$pb.TagNumber(6)
  void clearEvent() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $core.String get token => $_getSZ(0);
  @$pb.TagNumber(1)
  set token($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasToken() => $_has(0);
  @$pb.TagNumber(1)
  void clearToken() => $_clearField(1);

  @$pb.TagNumber(2)
  ToolStartEvent get toolStart => $_getN(1);
  @$pb.TagNumber(2)
  set toolStart(ToolStartEvent value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasToolStart() => $_has(1);
  @$pb.TagNumber(2)
  void clearToolStart() => $_clearField(2);
  @$pb.TagNumber(2)
  ToolStartEvent ensureToolStart() => $_ensure(1);

  @$pb.TagNumber(3)
  ToolCompleteEvent get toolComplete => $_getN(2);
  @$pb.TagNumber(3)
  set toolComplete(ToolCompleteEvent value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasToolComplete() => $_has(2);
  @$pb.TagNumber(3)
  void clearToolComplete() => $_clearField(3);
  @$pb.TagNumber(3)
  ToolCompleteEvent ensureToolComplete() => $_ensure(2);

  @$pb.TagNumber(4)
  $core.String get finalResponse => $_getSZ(3);
  @$pb.TagNumber(4)
  set finalResponse($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFinalResponse() => $_has(3);
  @$pb.TagNumber(4)
  void clearFinalResponse() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get error => $_getSZ(4);
  @$pb.TagNumber(5)
  set error($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasError() => $_has(4);
  @$pb.TagNumber(5)
  void clearError() => $_clearField(5);

  @$pb.TagNumber(6)
  ToolApprovalRequiredEvent get toolApprovalRequired => $_getN(5);
  @$pb.TagNumber(6)
  set toolApprovalRequired(ToolApprovalRequiredEvent value) =>
      $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasToolApprovalRequired() => $_has(5);
  @$pb.TagNumber(6)
  void clearToolApprovalRequired() => $_clearField(6);
  @$pb.TagNumber(6)
  ToolApprovalRequiredEvent ensureToolApprovalRequired() => $_ensure(5);
}

class ToolStartEvent extends $pb.GeneratedMessage {
  factory ToolStartEvent({
    $core.String? toolName,
    $core.String? arguments,
  }) {
    final result = ToolStartEvent._();
    if (toolName != null) result.toolName = toolName;
    if (arguments != null) result.arguments = arguments;
    return result;
  }

  ToolStartEvent._();

  factory ToolStartEvent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolStartEvent()..mergeFromBuffer(data, registry);
  factory ToolStartEvent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolStartEvent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ToolStartEvent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ToolStartEvent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'toolName')
    ..aOS(2, _omitFieldNames ? '' : 'arguments')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolStartEvent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolStartEvent copyWith(void Function(ToolStartEvent) updates) =>
      super.copyWith((message) => updates(message as ToolStartEvent))
          as ToolStartEvent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ToolStartEvent() / ToolStartEvent.new instead')
  static ToolStartEvent create() => ToolStartEvent._();
  static $pb.GeneratedMessage $_createMessage() => ToolStartEvent._();
  @$core.override
  ToolStartEvent createEmptyInstance() => ToolStartEvent._();
  @$core.pragma('dart2js:noInline')
  static ToolStartEvent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ToolStartEvent>(
          ToolStartEvent.$_createMessage);
  static ToolStartEvent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get toolName => $_getSZ(0);
  @$pb.TagNumber(1)
  set toolName($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasToolName() => $_has(0);
  @$pb.TagNumber(1)
  void clearToolName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get arguments => $_getSZ(1);
  @$pb.TagNumber(2)
  set arguments($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasArguments() => $_has(1);
  @$pb.TagNumber(2)
  void clearArguments() => $_clearField(2);
}

class ToolApprovalRequiredEvent extends $pb.GeneratedMessage {
  factory ToolApprovalRequiredEvent({
    $core.String? approvalId,
    $core.String? mcpServerName,
    $core.String? toolName,
    $core.String? arguments,
  }) {
    final result = ToolApprovalRequiredEvent._();
    if (approvalId != null) result.approvalId = approvalId;
    if (mcpServerName != null) result.mcpServerName = mcpServerName;
    if (toolName != null) result.toolName = toolName;
    if (arguments != null) result.arguments = arguments;
    return result;
  }

  ToolApprovalRequiredEvent._();

  factory ToolApprovalRequiredEvent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolApprovalRequiredEvent()..mergeFromBuffer(data, registry);
  factory ToolApprovalRequiredEvent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolApprovalRequiredEvent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ToolApprovalRequiredEvent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ToolApprovalRequiredEvent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'approvalId')
    ..aOS(2, _omitFieldNames ? '' : 'mcpServerName')
    ..aOS(3, _omitFieldNames ? '' : 'toolName')
    ..aOS(4, _omitFieldNames ? '' : 'arguments')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolApprovalRequiredEvent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolApprovalRequiredEvent copyWith(
          void Function(ToolApprovalRequiredEvent) updates) =>
      super.copyWith((message) => updates(message as ToolApprovalRequiredEvent))
          as ToolApprovalRequiredEvent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ToolApprovalRequiredEvent() / ToolApprovalRequiredEvent.new instead')
  static ToolApprovalRequiredEvent create() => ToolApprovalRequiredEvent._();
  static $pb.GeneratedMessage $_createMessage() =>
      ToolApprovalRequiredEvent._();
  @$core.override
  ToolApprovalRequiredEvent createEmptyInstance() =>
      ToolApprovalRequiredEvent._();
  @$core.pragma('dart2js:noInline')
  static ToolApprovalRequiredEvent getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ToolApprovalRequiredEvent>(
          ToolApprovalRequiredEvent.$_createMessage);
  static ToolApprovalRequiredEvent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get approvalId => $_getSZ(0);
  @$pb.TagNumber(1)
  set approvalId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasApprovalId() => $_has(0);
  @$pb.TagNumber(1)
  void clearApprovalId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get mcpServerName => $_getSZ(1);
  @$pb.TagNumber(2)
  set mcpServerName($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMcpServerName() => $_has(1);
  @$pb.TagNumber(2)
  void clearMcpServerName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get toolName => $_getSZ(2);
  @$pb.TagNumber(3)
  set toolName($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasToolName() => $_has(2);
  @$pb.TagNumber(3)
  void clearToolName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get arguments => $_getSZ(3);
  @$pb.TagNumber(4)
  set arguments($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasArguments() => $_has(3);
  @$pb.TagNumber(4)
  void clearArguments() => $_clearField(4);
}

class ToolCompleteEvent extends $pb.GeneratedMessage {
  factory ToolCompleteEvent({
    $core.String? toolName,
    $core.String? result,
    $fixnum.Int64? durationMs,
    $core.String? status,
  }) {
    final result$ = ToolCompleteEvent._();
    if (toolName != null) result$.toolName = toolName;
    if (result != null) result$.result = result;
    if (durationMs != null) result$.durationMs = durationMs;
    if (status != null) result$.status = status;
    return result$;
  }

  ToolCompleteEvent._();

  factory ToolCompleteEvent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolCompleteEvent()..mergeFromBuffer(data, registry);
  factory ToolCompleteEvent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolCompleteEvent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ToolCompleteEvent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ToolCompleteEvent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'toolName')
    ..aOS(2, _omitFieldNames ? '' : 'result')
    ..aInt64(3, _omitFieldNames ? '' : 'durationMs')
    ..aOS(4, _omitFieldNames ? '' : 'status')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolCompleteEvent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolCompleteEvent copyWith(void Function(ToolCompleteEvent) updates) =>
      super.copyWith((message) => updates(message as ToolCompleteEvent))
          as ToolCompleteEvent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ToolCompleteEvent() / ToolCompleteEvent.new instead')
  static ToolCompleteEvent create() => ToolCompleteEvent._();
  static $pb.GeneratedMessage $_createMessage() => ToolCompleteEvent._();
  @$core.override
  ToolCompleteEvent createEmptyInstance() => ToolCompleteEvent._();
  @$core.pragma('dart2js:noInline')
  static ToolCompleteEvent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ToolCompleteEvent>(
          ToolCompleteEvent.$_createMessage);
  static ToolCompleteEvent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get toolName => $_getSZ(0);
  @$pb.TagNumber(1)
  set toolName($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasToolName() => $_has(0);
  @$pb.TagNumber(1)
  void clearToolName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get result => $_getSZ(1);
  @$pb.TagNumber(2)
  set result($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasResult() => $_has(1);
  @$pb.TagNumber(2)
  void clearResult() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get durationMs => $_getI64(2);
  @$pb.TagNumber(3)
  set durationMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDurationMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearDurationMs() => $_clearField(3);

  /// Outcome of the tool call: "SUCCESS", "FAILURE", "TIMEOUT" or "REJECTED" (denied by the user).
  /// Empty from daemons that predate this field; clients treat empty as "SUCCESS".
  @$pb.TagNumber(4)
  $core.String get status => $_getSZ(3);
  @$pb.TagNumber(4)
  set status($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasStatus() => $_has(3);
  @$pb.TagNumber(4)
  void clearStatus() => $_clearField(4);
}

/// RAG operations messages
class IndexedDocument extends $pb.GeneratedMessage {
  factory IndexedDocument({
    $core.String? name,
    $core.int? chunkCount,
    $core.String? createdAt,
  }) {
    final result = IndexedDocument._();
    if (name != null) result.name = name;
    if (chunkCount != null) result.chunkCount = chunkCount;
    if (createdAt != null) result.createdAt = createdAt;
    return result;
  }

  IndexedDocument._();

  factory IndexedDocument.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IndexedDocument()..mergeFromBuffer(data, registry);
  factory IndexedDocument.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IndexedDocument()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IndexedDocument',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: IndexedDocument.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aI(2, _omitFieldNames ? '' : 'chunkCount')
    ..aOS(3, _omitFieldNames ? '' : 'createdAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IndexedDocument clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IndexedDocument copyWith(void Function(IndexedDocument) updates) =>
      super.copyWith((message) => updates(message as IndexedDocument))
          as IndexedDocument;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use IndexedDocument() / IndexedDocument.new instead')
  static IndexedDocument create() => IndexedDocument._();
  static $pb.GeneratedMessage $_createMessage() => IndexedDocument._();
  @$core.override
  IndexedDocument createEmptyInstance() => IndexedDocument._();
  @$core.pragma('dart2js:noInline')
  static IndexedDocument getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IndexedDocument>(
          IndexedDocument.$_createMessage);
  static IndexedDocument? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get chunkCount => $_getIZ(1);
  @$pb.TagNumber(2)
  set chunkCount($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasChunkCount() => $_has(1);
  @$pb.TagNumber(2)
  void clearChunkCount() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get createdAt => $_getSZ(2);
  @$pb.TagNumber(3)
  set createdAt($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCreatedAt() => $_has(2);
  @$pb.TagNumber(3)
  void clearCreatedAt() => $_clearField(3);
}

class ListDocumentsResponse extends $pb.GeneratedMessage {
  factory ListDocumentsResponse({
    $core.Iterable<IndexedDocument>? documents,
  }) {
    final result = ListDocumentsResponse._();
    if (documents != null) result.documents.addAll(documents);
    return result;
  }

  ListDocumentsResponse._();

  factory ListDocumentsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListDocumentsResponse()..mergeFromBuffer(data, registry);
  factory ListDocumentsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListDocumentsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListDocumentsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ListDocumentsResponse.$_createMessage)
    ..pPM<IndexedDocument>(1, _omitFieldNames ? '' : 'documents',
        subBuilder: IndexedDocument.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListDocumentsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListDocumentsResponse copyWith(
          void Function(ListDocumentsResponse) updates) =>
      super.copyWith((message) => updates(message as ListDocumentsResponse))
          as ListDocumentsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListDocumentsResponse() / ListDocumentsResponse.new instead')
  static ListDocumentsResponse create() => ListDocumentsResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListDocumentsResponse._();
  @$core.override
  ListDocumentsResponse createEmptyInstance() => ListDocumentsResponse._();
  @$core.pragma('dart2js:noInline')
  static ListDocumentsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListDocumentsResponse>(
          ListDocumentsResponse.$_createMessage);
  static ListDocumentsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<IndexedDocument> get documents => $_getList(0);
}

class DeleteDocumentRequest extends $pb.GeneratedMessage {
  factory DeleteDocumentRequest({
    $core.String? documentName,
  }) {
    final result = DeleteDocumentRequest._();
    if (documentName != null) result.documentName = documentName;
    return result;
  }

  DeleteDocumentRequest._();

  factory DeleteDocumentRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteDocumentRequest()..mergeFromBuffer(data, registry);
  factory DeleteDocumentRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteDocumentRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteDocumentRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: DeleteDocumentRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'documentName')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteDocumentRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteDocumentRequest copyWith(
          void Function(DeleteDocumentRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteDocumentRequest))
          as DeleteDocumentRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteDocumentRequest() / DeleteDocumentRequest.new instead')
  static DeleteDocumentRequest create() => DeleteDocumentRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteDocumentRequest._();
  @$core.override
  DeleteDocumentRequest createEmptyInstance() => DeleteDocumentRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteDocumentRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteDocumentRequest>(
          DeleteDocumentRequest.$_createMessage);
  static DeleteDocumentRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get documentName => $_getSZ(0);
  @$pb.TagNumber(1)
  set documentName($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDocumentName() => $_has(0);
  @$pb.TagNumber(1)
  void clearDocumentName() => $_clearField(1);
}

class IndexDocumentRequest extends $pb.GeneratedMessage {
  factory IndexDocumentRequest({
    $core.String? documentName,
    $core.String? content,
  }) {
    final result = IndexDocumentRequest._();
    if (documentName != null) result.documentName = documentName;
    if (content != null) result.content = content;
    return result;
  }

  IndexDocumentRequest._();

  factory IndexDocumentRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IndexDocumentRequest()..mergeFromBuffer(data, registry);
  factory IndexDocumentRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      IndexDocumentRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IndexDocumentRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: IndexDocumentRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'documentName')
    ..aOS(2, _omitFieldNames ? '' : 'content')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IndexDocumentRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IndexDocumentRequest copyWith(void Function(IndexDocumentRequest) updates) =>
      super.copyWith((message) => updates(message as IndexDocumentRequest))
          as IndexDocumentRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use IndexDocumentRequest() / IndexDocumentRequest.new instead')
  static IndexDocumentRequest create() => IndexDocumentRequest._();
  static $pb.GeneratedMessage $_createMessage() => IndexDocumentRequest._();
  @$core.override
  IndexDocumentRequest createEmptyInstance() => IndexDocumentRequest._();
  @$core.pragma('dart2js:noInline')
  static IndexDocumentRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<IndexDocumentRequest>(
          IndexDocumentRequest.$_createMessage);
  static IndexDocumentRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get documentName => $_getSZ(0);
  @$pb.TagNumber(1)
  set documentName($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDocumentName() => $_has(0);
  @$pb.TagNumber(1)
  void clearDocumentName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get content => $_getSZ(1);
  @$pb.TagNumber(2)
  set content($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearContent() => $_clearField(2);
}

class SearchDocumentsRequest extends $pb.GeneratedMessage {
  factory SearchDocumentsRequest({
    $core.String? query,
    $core.int? maxResults,
  }) {
    final result = SearchDocumentsRequest._();
    if (query != null) result.query = query;
    if (maxResults != null) result.maxResults = maxResults;
    return result;
  }

  SearchDocumentsRequest._();

  factory SearchDocumentsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchDocumentsRequest()..mergeFromBuffer(data, registry);
  factory SearchDocumentsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchDocumentsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SearchDocumentsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: SearchDocumentsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'query')
    ..aI(2, _omitFieldNames ? '' : 'maxResults')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchDocumentsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchDocumentsRequest copyWith(
          void Function(SearchDocumentsRequest) updates) =>
      super.copyWith((message) => updates(message as SearchDocumentsRequest))
          as SearchDocumentsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SearchDocumentsRequest() / SearchDocumentsRequest.new instead')
  static SearchDocumentsRequest create() => SearchDocumentsRequest._();
  static $pb.GeneratedMessage $_createMessage() => SearchDocumentsRequest._();
  @$core.override
  SearchDocumentsRequest createEmptyInstance() => SearchDocumentsRequest._();
  @$core.pragma('dart2js:noInline')
  static SearchDocumentsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SearchDocumentsRequest>(
          SearchDocumentsRequest.$_createMessage);
  static SearchDocumentsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get query => $_getSZ(0);
  @$pb.TagNumber(1)
  set query($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasQuery() => $_has(0);
  @$pb.TagNumber(1)
  void clearQuery() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get maxResults => $_getIZ(1);
  @$pb.TagNumber(2)
  set maxResults($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMaxResults() => $_has(1);
  @$pb.TagNumber(2)
  void clearMaxResults() => $_clearField(2);
}

class DocumentChunkResult extends $pb.GeneratedMessage {
  factory DocumentChunkResult({
    $core.int? id,
    $core.String? documentName,
    $core.int? chunkIndex,
    $core.String? content,
    $core.double? score,
  }) {
    final result = DocumentChunkResult._();
    if (id != null) result.id = id;
    if (documentName != null) result.documentName = documentName;
    if (chunkIndex != null) result.chunkIndex = chunkIndex;
    if (content != null) result.content = content;
    if (score != null) result.score = score;
    return result;
  }

  DocumentChunkResult._();

  factory DocumentChunkResult.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DocumentChunkResult()..mergeFromBuffer(data, registry);
  factory DocumentChunkResult.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DocumentChunkResult()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DocumentChunkResult',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: DocumentChunkResult.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'documentName')
    ..aI(3, _omitFieldNames ? '' : 'chunkIndex')
    ..aOS(4, _omitFieldNames ? '' : 'content')
    ..aD(5, _omitFieldNames ? '' : 'score', fieldType: $pb.PbFieldType.OF)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DocumentChunkResult clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DocumentChunkResult copyWith(void Function(DocumentChunkResult) updates) =>
      super.copyWith((message) => updates(message as DocumentChunkResult))
          as DocumentChunkResult;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use DocumentChunkResult() / DocumentChunkResult.new instead')
  static DocumentChunkResult create() => DocumentChunkResult._();
  static $pb.GeneratedMessage $_createMessage() => DocumentChunkResult._();
  @$core.override
  DocumentChunkResult createEmptyInstance() => DocumentChunkResult._();
  @$core.pragma('dart2js:noInline')
  static DocumentChunkResult getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DocumentChunkResult>(
          DocumentChunkResult.$_createMessage);
  static DocumentChunkResult? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get id => $_getIZ(0);
  @$pb.TagNumber(1)
  set id($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get documentName => $_getSZ(1);
  @$pb.TagNumber(2)
  set documentName($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDocumentName() => $_has(1);
  @$pb.TagNumber(2)
  void clearDocumentName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get chunkIndex => $_getIZ(2);
  @$pb.TagNumber(3)
  set chunkIndex($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasChunkIndex() => $_has(2);
  @$pb.TagNumber(3)
  void clearChunkIndex() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get content => $_getSZ(3);
  @$pb.TagNumber(4)
  set content($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasContent() => $_has(3);
  @$pb.TagNumber(4)
  void clearContent() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.double get score => $_getN(4);
  @$pb.TagNumber(5)
  set score($core.double value) => $_setFloat(4, value);
  @$pb.TagNumber(5)
  $core.bool hasScore() => $_has(4);
  @$pb.TagNumber(5)
  void clearScore() => $_clearField(5);
}

class SearchDocumentsResponse extends $pb.GeneratedMessage {
  factory SearchDocumentsResponse({
    $core.Iterable<DocumentChunkResult>? results,
  }) {
    final result = SearchDocumentsResponse._();
    if (results != null) result.results.addAll(results);
    return result;
  }

  SearchDocumentsResponse._();

  factory SearchDocumentsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchDocumentsResponse()..mergeFromBuffer(data, registry);
  factory SearchDocumentsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchDocumentsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SearchDocumentsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: SearchDocumentsResponse.$_createMessage)
    ..pPM<DocumentChunkResult>(1, _omitFieldNames ? '' : 'results',
        subBuilder: DocumentChunkResult.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchDocumentsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchDocumentsResponse copyWith(
          void Function(SearchDocumentsResponse) updates) =>
      super.copyWith((message) => updates(message as SearchDocumentsResponse))
          as SearchDocumentsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SearchDocumentsResponse() / SearchDocumentsResponse.new instead')
  static SearchDocumentsResponse create() => SearchDocumentsResponse._();
  static $pb.GeneratedMessage $_createMessage() => SearchDocumentsResponse._();
  @$core.override
  SearchDocumentsResponse createEmptyInstance() => SearchDocumentsResponse._();
  @$core.pragma('dart2js:noInline')
  static SearchDocumentsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SearchDocumentsResponse>(
          SearchDocumentsResponse.$_createMessage);
  static SearchDocumentsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<DocumentChunkResult> get results => $_getList(0);
}

class ArchiveSessionRequest extends $pb.GeneratedMessage {
  factory ArchiveSessionRequest({
    $core.String? sessionId,
    $core.int? maxHistoryLimit,
  }) {
    final result = ArchiveSessionRequest._();
    if (sessionId != null) result.sessionId = sessionId;
    if (maxHistoryLimit != null) result.maxHistoryLimit = maxHistoryLimit;
    return result;
  }

  ArchiveSessionRequest._();

  factory ArchiveSessionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ArchiveSessionRequest()..mergeFromBuffer(data, registry);
  factory ArchiveSessionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ArchiveSessionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ArchiveSessionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ArchiveSessionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sessionId')
    ..aI(2, _omitFieldNames ? '' : 'maxHistoryLimit')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ArchiveSessionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ArchiveSessionRequest copyWith(
          void Function(ArchiveSessionRequest) updates) =>
      super.copyWith((message) => updates(message as ArchiveSessionRequest))
          as ArchiveSessionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ArchiveSessionRequest() / ArchiveSessionRequest.new instead')
  static ArchiveSessionRequest create() => ArchiveSessionRequest._();
  static $pb.GeneratedMessage $_createMessage() => ArchiveSessionRequest._();
  @$core.override
  ArchiveSessionRequest createEmptyInstance() => ArchiveSessionRequest._();
  @$core.pragma('dart2js:noInline')
  static ArchiveSessionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ArchiveSessionRequest>(
          ArchiveSessionRequest.$_createMessage);
  static ArchiveSessionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sessionId => $_getSZ(0);
  @$pb.TagNumber(1)
  set sessionId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSessionId() => $_has(0);
  @$pb.TagNumber(1)
  void clearSessionId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get maxHistoryLimit => $_getIZ(1);
  @$pb.TagNumber(2)
  set maxHistoryLimit($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMaxHistoryLimit() => $_has(1);
  @$pb.TagNumber(2)
  void clearMaxHistoryLimit() => $_clearField(2);
}

class TrustMCPServerRequest extends $pb.GeneratedMessage {
  factory TrustMCPServerRequest({
    $core.String? name,
    $core.String? trustStatus,
  }) {
    final result = TrustMCPServerRequest._();
    if (name != null) result.name = name;
    if (trustStatus != null) result.trustStatus = trustStatus;
    return result;
  }

  TrustMCPServerRequest._();

  factory TrustMCPServerRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TrustMCPServerRequest()..mergeFromBuffer(data, registry);
  factory TrustMCPServerRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TrustMCPServerRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TrustMCPServerRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: TrustMCPServerRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'trustStatus')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TrustMCPServerRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TrustMCPServerRequest copyWith(
          void Function(TrustMCPServerRequest) updates) =>
      super.copyWith((message) => updates(message as TrustMCPServerRequest))
          as TrustMCPServerRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use TrustMCPServerRequest() / TrustMCPServerRequest.new instead')
  static TrustMCPServerRequest create() => TrustMCPServerRequest._();
  static $pb.GeneratedMessage $_createMessage() => TrustMCPServerRequest._();
  @$core.override
  TrustMCPServerRequest createEmptyInstance() => TrustMCPServerRequest._();
  @$core.pragma('dart2js:noInline')
  static TrustMCPServerRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TrustMCPServerRequest>(
          TrustMCPServerRequest.$_createMessage);
  static TrustMCPServerRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get trustStatus => $_getSZ(1);
  @$pb.TagNumber(2)
  set trustStatus($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTrustStatus() => $_has(1);
  @$pb.TagNumber(2)
  void clearTrustStatus() => $_clearField(2);
}

class ApproveToolCallRequest extends $pb.GeneratedMessage {
  factory ApproveToolCallRequest({
    $core.String? approvalId,
    $core.bool? approved,
    $core.bool? markSafe,
  }) {
    final result = ApproveToolCallRequest._();
    if (approvalId != null) result.approvalId = approvalId;
    if (approved != null) result.approved = approved;
    if (markSafe != null) result.markSafe = markSafe;
    return result;
  }

  ApproveToolCallRequest._();

  factory ApproveToolCallRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ApproveToolCallRequest()..mergeFromBuffer(data, registry);
  factory ApproveToolCallRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ApproveToolCallRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ApproveToolCallRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ApproveToolCallRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'approvalId')
    ..aOB(2, _omitFieldNames ? '' : 'approved')
    ..aOB(3, _omitFieldNames ? '' : 'markSafe')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ApproveToolCallRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ApproveToolCallRequest copyWith(
          void Function(ApproveToolCallRequest) updates) =>
      super.copyWith((message) => updates(message as ApproveToolCallRequest))
          as ApproveToolCallRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ApproveToolCallRequest() / ApproveToolCallRequest.new instead')
  static ApproveToolCallRequest create() => ApproveToolCallRequest._();
  static $pb.GeneratedMessage $_createMessage() => ApproveToolCallRequest._();
  @$core.override
  ApproveToolCallRequest createEmptyInstance() => ApproveToolCallRequest._();
  @$core.pragma('dart2js:noInline')
  static ApproveToolCallRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ApproveToolCallRequest>(
          ApproveToolCallRequest.$_createMessage);
  static ApproveToolCallRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get approvalId => $_getSZ(0);
  @$pb.TagNumber(1)
  set approvalId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasApprovalId() => $_has(0);
  @$pb.TagNumber(1)
  void clearApprovalId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get approved => $_getBF(1);
  @$pb.TagNumber(2)
  set approved($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasApproved() => $_has(1);
  @$pb.TagNumber(2)
  void clearApproved() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get markSafe => $_getBF(2);
  @$pb.TagNumber(3)
  set markSafe($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMarkSafe() => $_has(2);
  @$pb.TagNumber(3)
  void clearMarkSafe() => $_clearField(3);
}

class SecuritySettings extends $pb.GeneratedMessage {
  factory SecuritySettings({
    $core.String? sandboxMode,
    $core.String? sandboxPath,
    $core.bool? allowFileTools,
    $core.bool? allowTerminalTool,
    $core.bool? requireTerminalHitl,
  }) {
    final result = SecuritySettings._();
    if (sandboxMode != null) result.sandboxMode = sandboxMode;
    if (sandboxPath != null) result.sandboxPath = sandboxPath;
    if (allowFileTools != null) result.allowFileTools = allowFileTools;
    if (allowTerminalTool != null) result.allowTerminalTool = allowTerminalTool;
    if (requireTerminalHitl != null)
      result.requireTerminalHitl = requireTerminalHitl;
    return result;
  }

  SecuritySettings._();

  factory SecuritySettings.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SecuritySettings()..mergeFromBuffer(data, registry);
  factory SecuritySettings.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SecuritySettings()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SecuritySettings',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: SecuritySettings.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'sandboxMode')
    ..aOS(2, _omitFieldNames ? '' : 'sandboxPath')
    ..aOB(3, _omitFieldNames ? '' : 'allowFileTools')
    ..aOB(4, _omitFieldNames ? '' : 'allowTerminalTool')
    ..aOB(5, _omitFieldNames ? '' : 'requireTerminalHitl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SecuritySettings clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SecuritySettings copyWith(void Function(SecuritySettings) updates) =>
      super.copyWith((message) => updates(message as SecuritySettings))
          as SecuritySettings;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SecuritySettings() / SecuritySettings.new instead')
  static SecuritySettings create() => SecuritySettings._();
  static $pb.GeneratedMessage $_createMessage() => SecuritySettings._();
  @$core.override
  SecuritySettings createEmptyInstance() => SecuritySettings._();
  @$core.pragma('dart2js:noInline')
  static SecuritySettings getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SecuritySettings>(
          SecuritySettings.$_createMessage);
  static SecuritySettings? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get sandboxMode => $_getSZ(0);
  @$pb.TagNumber(1)
  set sandboxMode($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSandboxMode() => $_has(0);
  @$pb.TagNumber(1)
  void clearSandboxMode() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get sandboxPath => $_getSZ(1);
  @$pb.TagNumber(2)
  set sandboxPath($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSandboxPath() => $_has(1);
  @$pb.TagNumber(2)
  void clearSandboxPath() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get allowFileTools => $_getBF(2);
  @$pb.TagNumber(3)
  set allowFileTools($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAllowFileTools() => $_has(2);
  @$pb.TagNumber(3)
  void clearAllowFileTools() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get allowTerminalTool => $_getBF(3);
  @$pb.TagNumber(4)
  set allowTerminalTool($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAllowTerminalTool() => $_has(3);
  @$pb.TagNumber(4)
  void clearAllowTerminalTool() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get requireTerminalHitl => $_getBF(4);
  @$pb.TagNumber(5)
  set requireTerminalHitl($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRequireTerminalHitl() => $_has(4);
  @$pb.TagNumber(5)
  void clearRequireTerminalHitl() => $_clearField(5);
}

class UpdateSecuritySettingsRequest extends $pb.GeneratedMessage {
  factory UpdateSecuritySettingsRequest({
    SecuritySettings? settings,
  }) {
    final result = UpdateSecuritySettingsRequest._();
    if (settings != null) result.settings = settings;
    return result;
  }

  UpdateSecuritySettingsRequest._();

  factory UpdateSecuritySettingsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateSecuritySettingsRequest()..mergeFromBuffer(data, registry);
  factory UpdateSecuritySettingsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateSecuritySettingsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateSecuritySettingsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: UpdateSecuritySettingsRequest.$_createMessage)
    ..aOM<SecuritySettings>(1, _omitFieldNames ? '' : 'settings',
        subBuilder: SecuritySettings.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateSecuritySettingsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateSecuritySettingsRequest copyWith(
          void Function(UpdateSecuritySettingsRequest) updates) =>
      super.copyWith(
              (message) => updates(message as UpdateSecuritySettingsRequest))
          as UpdateSecuritySettingsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpdateSecuritySettingsRequest() / UpdateSecuritySettingsRequest.new instead')
  static UpdateSecuritySettingsRequest create() =>
      UpdateSecuritySettingsRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      UpdateSecuritySettingsRequest._();
  @$core.override
  UpdateSecuritySettingsRequest createEmptyInstance() =>
      UpdateSecuritySettingsRequest._();
  @$core.pragma('dart2js:noInline')
  static UpdateSecuritySettingsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpdateSecuritySettingsRequest>(
          UpdateSecuritySettingsRequest.$_createMessage);
  static UpdateSecuritySettingsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  SecuritySettings get settings => $_getN(0);
  @$pb.TagNumber(1)
  set settings(SecuritySettings value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSettings() => $_has(0);
  @$pb.TagNumber(1)
  void clearSettings() => $_clearField(1);
  @$pb.TagNumber(1)
  SecuritySettings ensureSettings() => $_ensure(0);
}

class SafeCommand extends $pb.GeneratedMessage {
  factory SafeCommand({
    $core.String? id,
    $core.String? pattern,
    $1.Timestamp? createdAt,
  }) {
    final result = SafeCommand._();
    if (id != null) result.id = id;
    if (pattern != null) result.pattern = pattern;
    if (createdAt != null) result.createdAt = createdAt;
    return result;
  }

  SafeCommand._();

  factory SafeCommand.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SafeCommand()..mergeFromBuffer(data, registry);
  factory SafeCommand.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SafeCommand()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SafeCommand',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: SafeCommand.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'pattern')
    ..aOM<$1.Timestamp>(3, _omitFieldNames ? '' : 'createdAt',
        subBuilder: $1.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SafeCommand clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SafeCommand copyWith(void Function(SafeCommand) updates) =>
      super.copyWith((message) => updates(message as SafeCommand))
          as SafeCommand;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SafeCommand() / SafeCommand.new instead')
  static SafeCommand create() => SafeCommand._();
  static $pb.GeneratedMessage $_createMessage() => SafeCommand._();
  @$core.override
  SafeCommand createEmptyInstance() => SafeCommand._();
  @$core.pragma('dart2js:noInline')
  static SafeCommand getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SafeCommand>(
          SafeCommand.$_createMessage);
  static SafeCommand? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get pattern => $_getSZ(1);
  @$pb.TagNumber(2)
  set pattern($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPattern() => $_has(1);
  @$pb.TagNumber(2)
  void clearPattern() => $_clearField(2);

  @$pb.TagNumber(3)
  $1.Timestamp get createdAt => $_getN(2);
  @$pb.TagNumber(3)
  set createdAt($1.Timestamp value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasCreatedAt() => $_has(2);
  @$pb.TagNumber(3)
  void clearCreatedAt() => $_clearField(3);
  @$pb.TagNumber(3)
  $1.Timestamp ensureCreatedAt() => $_ensure(2);
}

class ListSafeCommandsResponse extends $pb.GeneratedMessage {
  factory ListSafeCommandsResponse({
    $core.Iterable<SafeCommand>? commands,
  }) {
    final result = ListSafeCommandsResponse._();
    if (commands != null) result.commands.addAll(commands);
    return result;
  }

  ListSafeCommandsResponse._();

  factory ListSafeCommandsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListSafeCommandsResponse()..mergeFromBuffer(data, registry);
  factory ListSafeCommandsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListSafeCommandsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListSafeCommandsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: ListSafeCommandsResponse.$_createMessage)
    ..pPM<SafeCommand>(1, _omitFieldNames ? '' : 'commands',
        subBuilder: SafeCommand.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListSafeCommandsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListSafeCommandsResponse copyWith(
          void Function(ListSafeCommandsResponse) updates) =>
      super.copyWith((message) => updates(message as ListSafeCommandsResponse))
          as ListSafeCommandsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListSafeCommandsResponse() / ListSafeCommandsResponse.new instead')
  static ListSafeCommandsResponse create() => ListSafeCommandsResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListSafeCommandsResponse._();
  @$core.override
  ListSafeCommandsResponse createEmptyInstance() =>
      ListSafeCommandsResponse._();
  @$core.pragma('dart2js:noInline')
  static ListSafeCommandsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListSafeCommandsResponse>(
          ListSafeCommandsResponse.$_createMessage);
  static ListSafeCommandsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<SafeCommand> get commands => $_getList(0);
}

class AddSafeCommandRequest extends $pb.GeneratedMessage {
  factory AddSafeCommandRequest({
    $core.String? pattern,
  }) {
    final result = AddSafeCommandRequest._();
    if (pattern != null) result.pattern = pattern;
    return result;
  }

  AddSafeCommandRequest._();

  factory AddSafeCommandRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddSafeCommandRequest()..mergeFromBuffer(data, registry);
  factory AddSafeCommandRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddSafeCommandRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AddSafeCommandRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: AddSafeCommandRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'pattern')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddSafeCommandRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddSafeCommandRequest copyWith(
          void Function(AddSafeCommandRequest) updates) =>
      super.copyWith((message) => updates(message as AddSafeCommandRequest))
          as AddSafeCommandRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AddSafeCommandRequest() / AddSafeCommandRequest.new instead')
  static AddSafeCommandRequest create() => AddSafeCommandRequest._();
  static $pb.GeneratedMessage $_createMessage() => AddSafeCommandRequest._();
  @$core.override
  AddSafeCommandRequest createEmptyInstance() => AddSafeCommandRequest._();
  @$core.pragma('dart2js:noInline')
  static AddSafeCommandRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AddSafeCommandRequest>(
          AddSafeCommandRequest.$_createMessage);
  static AddSafeCommandRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get pattern => $_getSZ(0);
  @$pb.TagNumber(1)
  set pattern($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPattern() => $_has(0);
  @$pb.TagNumber(1)
  void clearPattern() => $_clearField(1);
}

class DeleteSafeCommandRequest extends $pb.GeneratedMessage {
  factory DeleteSafeCommandRequest({
    $core.String? id,
  }) {
    final result = DeleteSafeCommandRequest._();
    if (id != null) result.id = id;
    return result;
  }

  DeleteSafeCommandRequest._();

  factory DeleteSafeCommandRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteSafeCommandRequest()..mergeFromBuffer(data, registry);
  factory DeleteSafeCommandRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteSafeCommandRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteSafeCommandRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daemon'),
      createEmptyInstance: DeleteSafeCommandRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteSafeCommandRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteSafeCommandRequest copyWith(
          void Function(DeleteSafeCommandRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteSafeCommandRequest))
          as DeleteSafeCommandRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteSafeCommandRequest() / DeleteSafeCommandRequest.new instead')
  static DeleteSafeCommandRequest create() => DeleteSafeCommandRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteSafeCommandRequest._();
  @$core.override
  DeleteSafeCommandRequest createEmptyInstance() =>
      DeleteSafeCommandRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteSafeCommandRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteSafeCommandRequest>(
          DeleteSafeCommandRequest.$_createMessage);
  static DeleteSafeCommandRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
