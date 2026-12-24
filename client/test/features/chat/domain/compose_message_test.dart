// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/domain/attachment_envelope.dart';
import 'package:jun_client/src/features/chat/domain/attachment_file.dart';
import 'package:jun_client/src/features/chat/domain/compose_message.dart';

AttachedFile file(String name, {bool rag = false}) => AttachedFile(
  id: name,
  fileName: name,
  fileType: AttachmentFileType.fromFileName(name),
  sizeBytes: 10,
  processedContent: 'content of $name',
  addToRag: rag,
);

void main() {
  const compose = ComposeMessageWithAttachments();

  group('ComposeMessageWithAttachments', () {
    test('there is nothing to send without text or attachments', () {
      expect(compose('', const []), isNull);
      expect(compose('  \n ', const []), isNull);
    });

    test('plain text is sent unchanged with the default agent', () {
      final msg = compose(' hello ', const [])!;

      expect(msg.content, ' hello ');
      expect(msg.ragAttachments, isEmpty);
      expect(msg.agent, ComposeMessageWithAttachments.defaultAgent);
    });

    test(
      'the default agent is the ReAct agent with no custom instructions',
      () {
        const agent = ComposeMessageWithAttachments.defaultAgent;
        expect(agent.id, 'react-agent');
        expect(agent.name, 'ReAct Agent');
        expect(agent.systemInstructions, isEmpty);
      },
    );

    test('appends each attachment as an envelope after the user text', () {
      final a = file('a.md');
      final msg = compose('Review this', [a])!;

      // The daemon guardrail parses this exact layout (core/domain/guardrail.go).
      expect(
        msg.content,
        'Review this\n\n${AttachmentEnvelope.encodeAttachedFile(a)}',
      );
    });

    test('blank text with one attachment uses the singular default prompt', () {
      final msg = compose('  ', [file('a.csv')])!;
      final parsed = AttachmentEnvelope.parse(msg.content);

      expect(parsed.userText, 'Please analyze the attached document.');
      expect(parsed.attachments.single.fileName, 'a.csv');
    });

    test(
      'blank text with several attachments uses the plural default prompt',
      () {
        final msg = compose('', [file('a.csv'), file('b.json')])!;
        final parsed = AttachmentEnvelope.parse(msg.content);

        expect(parsed.userText, 'Please analyze the attached documents.');
        expect(parsed.attachments.map((a) => a.fileName), ['a.csv', 'b.json']);
      },
    );

    test('returns only RAG-flagged attachments for indexing, in order', () {
      final a = file('a.md', rag: true);
      final b = file('b.md');
      final c = file('c.md', rag: true);

      final msg = compose('x', [a, b, c])!;

      expect(msg.ragAttachments, [a, c]);
      expect(
        AttachmentEnvelope.parse(msg.content).attachments.length,
        3,
        reason: 'every attachment is still sent to the agent',
      );
    });
  });
}
