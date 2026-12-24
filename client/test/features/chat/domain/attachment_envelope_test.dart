// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/domain/attachment_envelope.dart';
import 'package:jun_client/src/features/chat/domain/attachment_file.dart';

void main() {
  group('AttachmentEnvelope (C-B11)', () {
    test('content with inner code fences round-trips intact', () {
      const doc =
          '# Notes\n```go\nfmt.Println(1)\n```\nAfter the code block.\n````\nfour\n````';
      final raw =
          'Review this\n\n${AttachmentEnvelope.encode(meta: {'name': 'notes.md'}, fileName: 'notes.md', content: doc)}';

      final parsed = AttachmentEnvelope.parse(raw);

      expect(parsed.userText, 'Review this');
      expect(parsed.attachments.single.fileName, 'notes.md');
      // A fixed ``` fence closed at the first inner block, cutting "After the code block." off.
      expect(parsed.attachments.single.content, doc);
    });

    test('the fence is longer than any backtick run in the content', () {
      final encoded = AttachmentEnvelope.encode(
        meta: const {},
        fileName: 'a.md',
        content: 'x ```` y',
      );
      expect(encoded, contains('\n`````attachment:a.md\n'));
      expect(encoded, endsWith('\n`````'));
    });

    test('parses legacy envelopes written with a plain ``` fence', () {
      const raw =
          'hi\n\n<!-- jun_attachment:{"name":"a.csv"} -->\n```attachment:a.csv\nid,val\n1,2\n```'
          '\n\n<!-- jun_attachment:{"name":"b.txt"} -->\n```attachment:b.txt\nb\n```';

      final parsed = AttachmentEnvelope.parse(raw);

      expect(parsed.attachments.map((a) => a.fileName), ['a.csv', 'b.txt']);
      expect(parsed.attachments.map((a) => a.content), ['id,val\n1,2', 'b']);
    });

    test('a message without envelopes is all user text', () {
      expect(AttachmentEnvelope.parse('plain').userText, 'plain');
      expect(AttachmentEnvelope.parse('plain').attachments, isEmpty);
    });

    test('a fence line with an info string ("```go") does not close the body', () {
      const raw =
          '<!-- jun_attachment:{"name":"a.md"} -->\n```attachment:a.md\nintro\n```go\ncode';
      expect(
        AttachmentEnvelope.parse(raw).attachments.single.content,
        'intro\n```go\ncode',
      );
    });
  });

  group('EnvelopeAttachment typed metadata', () {
    EnvelopeAttachment att(
      Map<String, dynamic> meta, {
      String fileName = 'f.txt',
      String? content,
    }) => EnvelopeAttachment(meta: meta, fileName: fileName, content: content);

    test('reads summary, RAG flag and token estimate', () {
      final a = att({'summary': '3 rows', 'rag': true, 'tokens': 1200});
      expect(a.summary, '3 rows');
      expect(a.isRagIndexed, isTrue);
      expect(a.estimatedTokens, 1200);
    });

    test('missing or malformed metadata falls back safely', () {
      final a = att({'rag': 'yes', 'tokens': 'many'});
      expect(a.summary, isNull);
      expect(a.isRagIndexed, isFalse, reason: 'only a JSON true marks RAG');
      expect(a.estimatedTokens, isNull);
      expect(att({}).isRagIndexed, isFalse);
    });

    test('a token count decoded as a double is a whole number', () {
      expect(att({'tokens': 12.0}).estimatedTokens, 12);
    });

    test('detects Excel by declared type or by file extension', () {
      expect(att({'type': 'excel'}, fileName: 'data').isExcel, isTrue);
      expect(att({'type': 'EXCEL'}, fileName: 'data').isExcel, isTrue);
      expect(att({}, fileName: 'Budget.XLSX').isExcel, isTrue);
      expect(att({}, fileName: 'old.xls').isExcel, isTrue);
      expect(att({'type': 'csv'}, fileName: 'a.csv').isExcel, isFalse);
    });

    test('trimmedContent strips the surrounding whitespace', () {
      expect(att({}, content: '\n body \n').trimmedContent, 'body');
      expect(att({}).trimmedContent, isNull);
    });
  });

  test('encodeAttachedFile round-trips the attached file metadata', () {
    const file = AttachedFile(
      id: '1',
      fileName: 'budget.xlsx',
      fileType: AttachmentFileType.excel,
      sizeBytes: 2048,
      processedContent: '{"rows":1}',
      summary: '1 sheet',
      addToRag: true,
    );

    final parsed = AttachmentEnvelope.parse(
      'hi\n\n${AttachmentEnvelope.encodeAttachedFile(file)}',
    );

    final a = parsed.attachments.single;
    expect(parsed.userText, 'hi');
    expect(a.fileName, 'budget.xlsx');
    expect(a.summary, '1 sheet');
    expect(a.isRagIndexed, isTrue);
    expect(a.isExcel, isTrue);
    expect(a.estimatedTokens, file.estimatedTokens);
    expect(a.trimmedContent, '{"rows":1}');
    expect(a.meta['size'], 2048);
    expect(a.meta['type'], 'excel');
  });
}
