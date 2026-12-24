// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';

import 'attachment_file.dart';

/// One attachment read back from a message envelope.
class EnvelopeAttachment {
  final Map<String, dynamic> meta;
  final String fileName;
  final String? content;

  const EnvelopeAttachment({
    required this.meta,
    required this.fileName,
    this.content,
  });

  /// Short human-readable description written by the file processor (e.g. "1 sheet (10 rows)").
  String? get summary => meta['summary']?.toString();

  /// Whether the user also indexed this attachment into RAG; only a JSON `true` counts.
  bool get isRagIndexed => meta['rag'] == true;

  /// Excel by declared type, or by extension for envelopes written without one.
  bool get isExcel =>
      meta['type']?.toString().toLowerCase() == AttachmentFileType.excel.name ||
      AttachmentFileType.fromFileName(fileName) == AttachmentFileType.excel;

  /// Token estimate recorded at encode time, or null when absent or not a number.
  int? get estimatedTokens {
    final tokens = meta['tokens'];
    return tokens is num ? tokens.toInt() : null;
  }

  /// The attachment body without surrounding whitespace, for display.
  String? get trimmedContent => content?.trim();
}

/// A message split into the user's text and its attachments.
class EnvelopeMessage {
  final String userText;
  final List<EnvelopeAttachment> attachments;

  const EnvelopeMessage({required this.userText, this.attachments = const []});
}

/// Encodes and parses the attachment envelope embedded in prompts:
///
/// `<!-- jun_attachment:{meta} -->`, a newline, an opening fence of N backticks followed by
/// `attachment:<name>`, the content, and a closing fence of the same N backticks on its own line.
///
/// N is one more than the longest backtick run in the content (at least 3), as in CommonMark: a
/// fixed ``` fence was closed early by any code block inside a Markdown attachment, truncating
/// the preview and leaking the rest of the file into the prompt as user text. The daemon's
/// guardrail parses the same format (core/domain/guardrail.go).
class AttachmentEnvelope {
  static const marker = '<!-- jun_attachment:';
  static final _openingFence = RegExp(r'(`{3,})attachment:([^\n]*)\n');

  /// Encodes an [AttachedFile] with the metadata [EnvelopeAttachment] reads back.
  static String encodeAttachedFile(AttachedFile file) {
    return encode(
      meta: {
        'name': file.fileName,
        'type': file.fileType.name,
        'size': file.sizeBytes,
        'rag': file.addToRag,
        'summary': file.summary,
        'tokens': file.estimatedTokens,
      },
      fileName: file.fileName,
      content: file.processedContent,
    );
  }

  /// Wraps [content] in an envelope whose fence cannot occur inside it.
  static String encode({
    required Map<String, dynamic> meta,
    required String fileName,
    required String content,
  }) {
    final fence = '`' * _fenceLength(content);
    return '$marker${jsonEncode(meta)} -->\n${fence}attachment:$fileName\n$content\n$fence';
  }

  static int _fenceLength(String content) {
    var longest = 0;
    var run = 0;
    for (final unit in content.codeUnits) {
      run = unit == 0x60 ? run + 1 : 0;
      if (run > longest) longest = run;
    }
    return longest >= 3 ? longest + 1 : 3;
  }

  /// Splits [raw] into the text before the first envelope and every attachment.
  static EnvelopeMessage parse(String raw) {
    final first = raw.indexOf(marker);
    if (first == -1) return EnvelopeMessage(userText: raw);

    final attachments = <EnvelopeAttachment>[];
    var pos = first;
    while (true) {
      final markerIndex = raw.indexOf(marker, pos);
      if (markerIndex == -1) break;
      final commentEnd = raw.indexOf('-->', markerIndex + marker.length);
      if (commentEnd == -1) break;

      Map<String, dynamic> meta = const {};
      try {
        final decoded = jsonDecode(
          raw.substring(markerIndex + marker.length, commentEnd).trim(),
        );
        if (decoded is Map<String, dynamic>) meta = decoded;
      } catch (_) {}

      final afterComment = commentEnd + 3;
      pos = afterComment;
      final nextMarker = raw.indexOf(marker, afterComment);
      final searchEnd = nextMarker == -1 ? raw.length : nextMarker;
      final opening = _openingFence.firstMatch(
        raw.substring(afterComment, searchEnd),
      );

      String? content;
      var fileName = meta['name']?.toString();
      if (opening != null) {
        final fence = opening.group(1)!;
        fileName ??= opening.group(2)!.trim();
        final contentStart = afterComment + opening.end;
        final closing = _closingFence(raw, fence, contentStart);
        if (closing == -1) {
          content = raw.substring(contentStart);
          pos = raw.length;
        } else {
          content = raw.substring(contentStart, closing);
          pos = closing + 1 + fence.length;
        }
      }

      if (fileName != null && fileName.isNotEmpty) {
        attachments.add(
          EnvelopeAttachment(meta: meta, fileName: fileName, content: content),
        );
      }
    }

    return EnvelopeMessage(
      userText: raw.substring(0, first).trim(),
      attachments: attachments,
    );
  }

  /// Index of the newline starting the closing [fence]: a line made of exactly that fence,
  /// optionally followed by spaces (CommonMark), so a line such as "```go" never closes it.
  static int _closingFence(String raw, String fence, int from) {
    var idx = raw.indexOf('\n$fence', from);
    while (idx != -1) {
      final after = idx + 1 + fence.length;
      final lineEnd = raw.indexOf('\n', after);
      final rest = raw.substring(after, lineEnd == -1 ? raw.length : lineEnd);
      if (rest.trimRight().isEmpty) return idx;
      idx = raw.indexOf('\n$fence', after);
    }
    return -1;
  }
}
