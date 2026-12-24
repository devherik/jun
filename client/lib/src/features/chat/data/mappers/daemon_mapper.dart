// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart'
    as pb_timestamp;

import '../../../../core/grpc/generated/daemon.pb.dart' as pb;
import '../../domain/entities/entities.dart' as domain;
import '../../domain/tool_execution_step.dart';

/// Translates between generated gRPC/Protobuf DTOs (`pb.*`) and pure Dart domain entities (`domain.*`).
class DaemonMapper {
  const DaemonMapper._();

  static pb_timestamp.Timestamp _toProtoTimestamp(DateTime dt) {
    final millis = dt.toUtc().millisecondsSinceEpoch;
    final seconds = millis ~/ 1000;
    final nanos = (millis % 1000) * 1000000;
    return pb_timestamp.Timestamp(
      seconds: $fixnum.Int64(seconds),
      nanos: nanos,
    );
  }

  // --- Sessions & Messages ---

  static domain.ChatSession toDomainSession(pb.ChatSession s) {
    return domain.ChatSession(
      id: s.id,
      title: s.title,
      createdAt: s.hasCreatedAt() ? s.createdAt.toDateTime() : null,
      systemPromptOverride: s.systemPromptOverride,
    );
  }

  static domain.Message toDomainMessage(pb.Message m) {
    return domain.Message(
      id: m.id,
      sessionId: m.sessionId,
      sender: m.sender,
      content: m.content,
      createdAt: m.hasCreatedAt() ? m.createdAt.toDateTime() : null,
    );
  }

  // --- Agents & Tools ---

  static domain.ToolDefinition toDomainToolDefinition(pb.ToolDefinition t) {
    return domain.ToolDefinition(
      name: t.name,
      description: t.description,
      inputSchema: t.inputSchema,
    );
  }

  static pb.ToolDefinition toProtoToolDefinition(domain.ToolDefinition t) {
    return pb.ToolDefinition(
      name: t.name,
      description: t.description,
      inputSchema: t.inputSchema,
    );
  }

  static domain.Agent toDomainAgent(pb.Agent a) {
    return domain.Agent(
      id: a.id,
      name: a.name,
      systemInstructions: a.systemInstructions,
      allowedTools: a.allowedTools
          .map(toDomainToolDefinition)
          .toList(growable: false),
    );
  }

  static pb.Agent toProtoAgent(domain.Agent a) {
    return pb.Agent(
      id: a.id,
      name: a.name,
      systemInstructions: a.systemInstructions,
      allowedTools: a.allowedTools.map(toProtoToolDefinition),
    );
  }

  // --- Workflow Streaming Events ---

  static domain.ToolStartEvent toDomainToolStartEvent(pb.ToolStartEvent e) {
    return domain.ToolStartEvent(toolName: e.toolName, arguments: e.arguments);
  }

  static domain.ToolCompleteEvent toDomainToolCompleteEvent(
    pb.ToolCompleteEvent e,
  ) {
    return domain.ToolCompleteEvent(
      toolName: e.toolName,
      result: e.result,
      durationMs: e.durationMs.toInt(),
      status: toolStatusFromWire(e.status),
    );
  }

  /// Maps the daemon's `ToolCompleteEvent.status` string. Empty means a daemon that predates the
  /// field (success); TIMEOUT has no distinct UI state and shows as a failure. An unknown value
  /// also maps to failure: never claim success for an outcome the client does not understand.
  static ToolExecutionStatus toolStatusFromWire(String status) {
    switch (status) {
      case '':
      case 'SUCCESS':
        return ToolExecutionStatus.success;
      case 'REJECTED':
        return ToolExecutionStatus.rejected;
      default:
        return ToolExecutionStatus.failure;
    }
  }

  static domain.ToolApprovalRequiredEvent toDomainToolApprovalRequiredEvent(
    pb.ToolApprovalRequiredEvent e,
  ) {
    return domain.ToolApprovalRequiredEvent(
      approvalId: e.approvalId,
      mcpServerName: e.mcpServerName,
      toolName: e.toolName,
      arguments: e.arguments,
    );
  }

  static domain.WorkflowResponse toDomainWorkflowResponse(
    pb.WorkflowResponse r,
  ) {
    switch (r.whichEvent()) {
      case pb.WorkflowResponse_Event.token:
        return domain.WorkflowResponse(token: r.token);
      case pb.WorkflowResponse_Event.toolStart:
        return domain.WorkflowResponse(
          toolStart: toDomainToolStartEvent(r.toolStart),
        );
      case pb.WorkflowResponse_Event.toolComplete:
        return domain.WorkflowResponse(
          toolComplete: toDomainToolCompleteEvent(r.toolComplete),
        );
      case pb.WorkflowResponse_Event.finalResponse:
        return domain.WorkflowResponse(finalResponse: r.finalResponse);
      case pb.WorkflowResponse_Event.error:
        return domain.WorkflowResponse(error: r.error);
      case pb.WorkflowResponse_Event.toolApprovalRequired:
        return domain.WorkflowResponse(
          toolApprovalRequired: toDomainToolApprovalRequiredEvent(
            r.toolApprovalRequired,
          ),
        );
      case pb.WorkflowResponse_Event.notSet:
        return const domain.WorkflowResponse();
    }
  }

  // --- Configuration (Providers, Models, MCP, Security) ---

  static domain.LLMProviderConfig toDomainLLMProviderConfig(
    pb.LLMProviderConfig p,
  ) {
    return domain.LLMProviderConfig(
      id: p.id,
      provider: p.provider,
      apiKey: p.apiKey,
      baseUrl: p.baseUrl,
      isActive: p.isActive,
    );
  }

  static pb.LLMProviderConfig toProtoLLMProviderConfig(
    domain.LLMProviderConfig p,
  ) {
    return pb.LLMProviderConfig(
      id: p.id,
      provider: p.provider,
      apiKey: p.apiKey,
      baseUrl: p.baseUrl,
      isActive: p.isActive,
    );
  }

  static domain.LLMModel toDomainLLMModel(pb.LLMModel m) {
    return domain.LLMModel(
      id: m.id,
      providerId: m.providerId,
      modelName: m.modelName,
      displayName: m.displayName,
      isActive: m.isActive,
      createdAt: m.hasCreatedAt() ? m.createdAt.toDateTime() : null,
    );
  }

  static pb.LLMModel toProtoLLMModel(domain.LLMModel m) {
    return pb.LLMModel(
      id: m.id,
      providerId: m.providerId,
      modelName: m.modelName,
      displayName: m.displayName,
      isActive: m.isActive,
      createdAt: m.createdAt != null ? _toProtoTimestamp(m.createdAt!) : null,
    );
  }

  static domain.MCPServer toDomainMCPServer(pb.MCPServer s) {
    return domain.MCPServer(
      name: s.name,
      transport: s.transport,
      executionPath: s.executionPath,
      args: List<String>.unmodifiable(s.args),
      isActive: s.isActive,
      tools: s.tools.map(toDomainToolDefinition).toList(growable: false),
      isRunning: s.isRunning,
      trustStatus: s.trustStatus,
      env: Map<String, String>.unmodifiable(s.env),
      headers: Map<String, String>.unmodifiable(s.headers),
    );
  }

  static pb.MCPServer toProtoMCPServer(domain.MCPServer s) {
    return pb.MCPServer(
      name: s.name,
      transport: s.transport,
      executionPath: s.executionPath,
      args: s.args,
      isActive: s.isActive,
      tools: s.tools.map(toProtoToolDefinition),
      isRunning: s.isRunning,
      trustStatus: s.trustStatus,
      env: s.env.entries,
      headers: s.headers.entries,
    );
  }

  static domain.SecuritySettings toDomainSecuritySettings(
    pb.SecuritySettings s,
  ) {
    return domain.SecuritySettings(
      sandboxMode: s.sandboxMode,
      sandboxPath: s.sandboxPath,
      allowFileTools: s.allowFileTools,
      allowTerminalTool: s.allowTerminalTool,
      requireTerminalHitl: s.requireTerminalHitl,
    );
  }

  static pb.SecuritySettings toProtoSecuritySettings(
    domain.SecuritySettings s,
  ) {
    return pb.SecuritySettings(
      sandboxMode: s.sandboxMode,
      sandboxPath: s.sandboxPath,
      allowFileTools: s.allowFileTools,
      allowTerminalTool: s.allowTerminalTool,
      requireTerminalHitl: s.requireTerminalHitl,
    );
  }

  static domain.SafeCommand toDomainSafeCommand(pb.SafeCommand c) {
    return domain.SafeCommand(
      id: c.id,
      pattern: c.pattern,
      createdAt: c.hasCreatedAt() ? c.createdAt.toDateTime() : null,
    );
  }

  // --- Telemetry & RAG ---

  static domain.LLMCallTelemetry toDomainLLMCallTelemetry(
    pb.LLMCallTelemetry c,
  ) {
    return domain.LLMCallTelemetry(
      id: c.id,
      sessionId: c.sessionId,
      model: c.model,
      promptTokens: c.promptTokens,
      completionTokens: c.completionTokens,
      totalTokens: c.totalTokens,
      durationMs: c.durationMs.toInt(),
      createdAt: c.hasCreatedAt() ? c.createdAt.toDateTime() : null,
    );
  }

  static domain.ToolCallTelemetry toDomainToolCallTelemetry(
    pb.ToolCallTelemetry c,
  ) {
    return domain.ToolCallTelemetry(
      id: c.id,
      sessionId: c.sessionId,
      llmCallId: c.llmCallId,
      toolName: c.toolName,
      arguments: c.arguments,
      status: c.status,
      durationMs: c.durationMs.toInt(),
      createdAt: c.hasCreatedAt() ? c.createdAt.toDateTime() : null,
    );
  }

  static domain.IndexedDocument toDomainIndexedDocument(pb.IndexedDocument d) {
    return domain.IndexedDocument(
      name: d.name,
      chunkCount: d.chunkCount,
      createdAt: d.createdAt,
    );
  }

  static domain.DocumentChunkResult toDomainDocumentChunkResult(
    pb.DocumentChunkResult r,
  ) {
    return domain.DocumentChunkResult(
      id: r.id,
      documentName: r.documentName,
      content: r.content,
      score: r.score,
    );
  }

  static domain.SearchDocumentsResponse toDomainSearchDocumentsResponse(
    pb.SearchDocumentsResponse r,
  ) {
    return domain.SearchDocumentsResponse(
      results: r.results
          .map(toDomainDocumentChunkResult)
          .toList(growable: false),
    );
  }
}
