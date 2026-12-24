// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/domain/tool_execution_step.dart';

void main() {
  group('ToolExecutionStep Tests', () {
    test('initializes with default values', () {
      final step = ToolExecutionStep(
        id: 'step-1',
        toolName: 'rag_search',
        arguments: '{"query": "architecture"}',
      );

      expect(step.id, 'step-1');
      expect(step.toolName, 'rag_search');
      expect(step.arguments, '{"query": "architecture"}');
      expect(step.result, isNull);
      expect(step.durationMs, isNull);
      expect(step.status, ToolExecutionStatus.executing);
      expect(step.timestamp, isNotNull);
    });

    test('formattedArguments and formattedResult getter work properly', () {
      final step = ToolExecutionStep(
        id: 'step-2',
        toolName: 'read_file',
        arguments: '{"path":"/tmp/test.txt"}',
        result: '{"content":"hello world"}',
        durationMs: 42,
        status: ToolExecutionStatus.success,
      );

      expect(step.formattedArguments, contains('"path": "/tmp/test.txt"'));
      expect(step.formattedResult, contains('"content": "hello world"'));
    });

    test('copyWith properly updates fields', () {
      final step = ToolExecutionStep(
        id: 'step-3',
        toolName: 'bash',
        arguments: '{"cmd":"ls"}',
        status: ToolExecutionStatus.executing,
      );

      final updated = step.copyWith(
        result: () => 'file1.txt\nfile2.txt',
        durationMs: () => 120,
        status: ToolExecutionStatus.success,
      );

      expect(updated.id, 'step-3');
      expect(updated.toolName, 'bash');
      expect(updated.result, 'file1.txt\nfile2.txt');
      expect(updated.durationMs, 120);
      expect(updated.status, ToolExecutionStatus.success);
    });
  });
}
