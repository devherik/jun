// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/core/grpc/generated/daemon.pb.dart' as pb;
import 'package:jun_client/src/features/chat/data/mappers/daemon_mapper.dart';
import 'package:jun_client/src/features/chat/domain/tool_execution_step.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart'
    as domain;
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart'
    as pb_timestamp;

void main() {
  group('DaemonMapper Tests', () {
    test('maps wire tool status onto ToolExecutionStatus', () {
      const cases = {
        '': ToolExecutionStatus.success, // daemons that predate the field
        'SUCCESS': ToolExecutionStatus.success,
        'FAILURE': ToolExecutionStatus.failure,
        'TIMEOUT': ToolExecutionStatus.failure,
        'REJECTED': ToolExecutionStatus.rejected,
        'SOMETHING_NEW': ToolExecutionStatus.failure, // never claim success
      };
      cases.forEach((wire, expected) {
        final event = DaemonMapper.toDomainToolCompleteEvent(
          pb.ToolCompleteEvent(toolName: 't', status: wire),
        );
        expect(event.status, expected, reason: 'wire status "$wire"');
      });
    });

    test('maps ChatSession and Message with timestamps', () {
      final ts = pb_timestamp.Timestamp(
        seconds: $fixnum.Int64(1700000000),
        nanos: 0,
      );
      final pbSession = pb.ChatSession(
        id: 'sess-1',
        title: 'Test Session',
        createdAt: ts,
        systemPromptOverride: 'Be concise',
      );

      final domainSession = DaemonMapper.toDomainSession(pbSession);
      expect(domainSession.id, 'sess-1');
      expect(domainSession.title, 'Test Session');
      expect(domainSession.systemPromptOverride, 'Be concise');
      expect(domainSession.createdAt, isNotNull);

      final pbMsg = pb.Message(
        id: 'msg-1',
        sessionId: 'sess-1',
        sender: 'USER',
        content: 'Hello',
        createdAt: ts,
      );
      final domainMsg = DaemonMapper.toDomainMessage(pbMsg);
      expect(domainMsg.id, 'msg-1');
      expect(domainMsg.sessionId, 'sess-1');
      expect(domainMsg.sender, 'USER');
      expect(domainMsg.senderRole, domain.MessageSender.user);
      expect(domainMsg.content, 'Hello');
      expect(domainMsg.createdAt, isNotNull);
    });

    test('maps Agent and ToolDefinition round-trip', () {
      const domainAgent = domain.Agent(
        id: 'agent-1',
        name: 'Coder',
        systemInstructions: 'Write clean code',
        allowedTools: [
          domain.ToolDefinition(
            name: 'read_file',
            description: 'Read a file',
            inputSchema: '{"type":"object"}',
          ),
        ],
      );

      final pbAgent = DaemonMapper.toProtoAgent(domainAgent);
      expect(pbAgent.id, 'agent-1');
      expect(pbAgent.name, 'Coder');
      expect(pbAgent.systemInstructions, 'Write clean code');
      expect(pbAgent.allowedTools.length, 1);
      expect(pbAgent.allowedTools.first.name, 'read_file');

      final mappedBack = DaemonMapper.toDomainAgent(pbAgent);
      expect(mappedBack, equals(domainAgent));
    });

    test('maps WorkflowResponse variants accurately', () {
      final tokenRes = DaemonMapper.toDomainWorkflowResponse(
        pb.WorkflowResponse(token: 'abc'),
      );
      expect(tokenRes.whichEvent(), domain.WorkflowResponse_Event.token);
      expect(tokenRes.token, 'abc');

      final startRes = DaemonMapper.toDomainWorkflowResponse(
        pb.WorkflowResponse(
          toolStart: pb.ToolStartEvent(
            toolName: 'search',
            arguments: '{"q":"go"}',
          ),
        ),
      );
      expect(startRes.whichEvent(), domain.WorkflowResponse_Event.toolStart);
      expect(startRes.toolStart.toolName, 'search');
      expect(startRes.toolStart.arguments, '{"q":"go"}');

      final completeRes = DaemonMapper.toDomainWorkflowResponse(
        pb.WorkflowResponse(
          toolComplete: pb.ToolCompleteEvent(
            toolName: 'search',
            result: 'ok',
            durationMs: $fixnum.Int64(42),
          ),
        ),
      );
      expect(
        completeRes.whichEvent(),
        domain.WorkflowResponse_Event.toolComplete,
      );
      expect(completeRes.toolComplete.durationMs, 42);
      expect(
        completeRes.toolComplete.status,
        ToolExecutionStatus.success,
        reason: 'a daemon without the status field sends an empty string',
      );

      final approvalRes = DaemonMapper.toDomainWorkflowResponse(
        pb.WorkflowResponse(
          toolApprovalRequired: pb.ToolApprovalRequiredEvent(
            approvalId: 'app-1',
            mcpServerName: 'fs',
            toolName: 'write_file',
            arguments: '{}',
          ),
        ),
      );
      expect(
        approvalRes.whichEvent(),
        domain.WorkflowResponse_Event.toolApprovalRequired,
      );
      expect(approvalRes.toolApprovalRequired.approvalId, 'app-1');
      expect(approvalRes.toolApprovalRequired.mcpServerName, 'fs');
    });

    test('maps MCPServer with env and headers round-trip', () {
      const server = domain.MCPServer(
        name: 'github',
        transport: 'STDIO',
        executionPath: 'npx',
        args: ['-y', 'server-github'],
        isActive: true,
        isRunning: true,
        trustStatus: 'TRUSTED',
        env: {'TOKEN': 'secret'},
        headers: {'Authorization': 'Bearer x'},
      );

      final pbServer = DaemonMapper.toProtoMCPServer(server);
      expect(pbServer.name, 'github');
      expect(pbServer.env['TOKEN'], 'secret');
      expect(pbServer.headers['Authorization'], 'Bearer x');

      final mappedBack = DaemonMapper.toDomainMCPServer(pbServer);
      expect(mappedBack.name, 'github');
      expect(mappedBack.args, ['-y', 'server-github']);
      expect(mappedBack.env, {'TOKEN': 'secret'});
      expect(mappedBack.headers, {'Authorization': 'Bearer x'});
      expect(mappedBack, equals(server));
    });

    test('maps Telemetry and RAG entities accurately', () {
      final ts = pb_timestamp.Timestamp(
        seconds: $fixnum.Int64(1700000000),
        nanos: 0,
      );
      final pbLlm = pb.LLMCallTelemetry(
        id: 'llm-1',
        sessionId: 'sess-1',
        model: 'gemini-2.0-flash',
        promptTokens: 100,
        completionTokens: 50,
        totalTokens: 150,
        durationMs: $fixnum.Int64(320),
        createdAt: ts,
      );
      final domainLlm = DaemonMapper.toDomainLLMCallTelemetry(pbLlm);
      expect(domainLlm.id, 'llm-1');
      expect(domainLlm.totalTokens, 150);
      expect(domainLlm.durationMs, 320);
      expect(domainLlm.hasCreatedAt(), isTrue);

      final pbTool = pb.ToolCallTelemetry(
        id: 'tool-1',
        sessionId: 'sess-1',
        llmCallId: 'llm-1',
        toolName: 'rag_search',
        arguments: '{}',
        status: 'SUCCESS',
        durationMs: $fixnum.Int64(15),
        createdAt: ts,
      );
      final domainTool = DaemonMapper.toDomainToolCallTelemetry(pbTool);
      expect(domainTool.id, 'tool-1');
      expect(domainTool.durationMs, 15);
      expect(domainTool.hasCreatedAt(), isTrue);
    });
  });
}
