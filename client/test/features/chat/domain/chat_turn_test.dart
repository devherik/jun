// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/domain/chat_turn.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';

void main() {
  group('ChatTurn Tests', () {
    test('groups messages into chat turns with associated tool steps', () {
      final messages = [
        Message(
          id: '1',
          sessionId: 's1',
          sender: 'USER',
          content: 'Find my config file',
        ),
        Message(
          id: '2',
          sessionId: 's1',
          sender: 'AGENT',
          content:
              'tool_call:{"name":"search_file","args":{"pattern":"*.conf"}}',
        ),
        Message(
          id: '3',
          sessionId: 's1',
          sender: 'TOOL',
          content: '{"found": ["/etc/jun.conf"]}',
        ),
        Message(
          id: '4',
          sessionId: 's1',
          sender: 'AGENT',
          content: 'I found your config file at `/etc/jun.conf`.',
        ),
      ];

      final turns = ChatTurn.fromMessages(messages);

      expect(turns.length, 2);
      expect(turns[0].message.sender, 'USER');
      expect(turns[0].message.content, 'Find my config file');
      expect(turns[0].hasSecondaryThoughts, isFalse);

      expect(turns[1].message.sender, 'AGENT');
      expect(
        turns[1].message.content,
        'I found your config file at `/etc/jun.conf`.',
      );
      expect(turns[1].hasSecondaryThoughts, isTrue);
      expect(turns[1].toolSteps.length, 1);
      expect(turns[1].toolSteps.first.toolName, 'search_file');
      expect(turns[1].toolSteps.first.arguments, '{"pattern":"*.conf"}');
      expect(turns[1].toolSteps.first.result, '{"found": ["/etc/jun.conf"]}');
    });

    test('handles turns without tool calls correctly', () {
      final messages = [
        Message(id: '1', sessionId: 's1', sender: 'USER', content: 'Hello'),
        Message(
          id: '2',
          sessionId: 's1',
          sender: 'AGENT',
          content: 'Hi there!',
        ),
      ];

      final turns = ChatTurn.fromMessages(messages);

      expect(turns.length, 2);
      expect(turns[0].hasSecondaryThoughts, isFalse);
      expect(turns[1].hasSecondaryThoughts, isFalse);
      expect(turns[1].toolSteps, isEmpty);
    });

    test('handles multiple sequential tool calls in a single turn', () {
      final messages = [
        Message(
          id: '1',
          sessionId: 's1',
          sender: 'USER',
          content: 'Check system',
        ),
        Message(
          id: '2',
          sessionId: 's1',
          sender: 'AGENT',
          content: 'tool_call:{"name":"check_cpu","args":{}}',
        ),
        Message(
          id: '3',
          sessionId: 's1',
          sender: 'TOOL',
          content: '{"cpu": "15%"}',
        ),
        Message(
          id: '4',
          sessionId: 's1',
          sender: 'AGENT',
          content: 'tool_call:{"name":"check_memory","args":{}}',
        ),
        Message(
          id: '5',
          sessionId: 's1',
          sender: 'TOOL',
          content: '{"ram": "42%"}',
        ),
        Message(
          id: '6',
          sessionId: 's1',
          sender: 'AGENT',
          content: 'System is healthy: CPU 15%, RAM 42%.',
        ),
      ];

      final turns = ChatTurn.fromMessages(messages);

      expect(turns.length, 2);
      expect(turns[1].toolSteps.length, 2);
      expect(turns[1].toolSteps[0].toolName, 'check_cpu');
      expect(turns[1].toolSteps[0].result, '{"cpu": "15%"}');
      expect(turns[1].toolSteps[1].toolName, 'check_memory');
      expect(turns[1].toolSteps[1].result, '{"ram": "42%"}');
    });

    test('only an exact USER sender starts a user turn', () {
      // MessageSender.fromString maps unknown values to user; sender matching must stay exact so
      // an unrecognized or differently-cased sender cannot open a user turn and flush tool steps.
      final messages = [
        Message(
          id: '1',
          sender: MessageSender.agent.value,
          content: 'tool_call:{"name":"read_file","args":{}}',
        ),
        Message(id: '2', sender: 'user', content: 'lowercase sender'),
        Message(id: '3', sender: '', content: 'missing sender'),
        Message(id: '4', sender: MessageSender.tool.value, content: 'ok'),
        Message(id: '5', sender: MessageSender.agent.value, content: 'Done.'),
      ];

      final turns = ChatTurn.fromMessages(messages);

      expect(turns.map((t) => t.message.id), ['2', '3', '5']);
      expect(turns.last.toolSteps.single.toolName, 'read_file');
      expect(turns.last.toolSteps.single.result, 'ok');
    });

    test('synthesized turns for unanswered tool steps are agent turns', () {
      final turns = ChatTurn.fromMessages([
        Message(
          id: '1',
          sender: MessageSender.agent.value,
          content: 'tool_call:{"name":"read_file","args":{}}',
        ),
      ]);

      expect(turns.single.message.sender, MessageSender.agent.value);
      expect(turns.single.toolSteps.single.toolName, 'read_file');
    });
  });
}
