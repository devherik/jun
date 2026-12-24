// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../domain/attachment_file.dart';
import '../domain/attachment_guardrail.dart';
import '../domain/file_processor.dart';
import 'default_attachment_guardrail.dart';
import 'excel_to_json_converter.dart';

/// Default implementation of [AttachmentFileProcessor] supporting text, markdown, json, csv, and excel spreadsheets.
class DefaultAttachmentFileProcessor implements AttachmentFileProcessor {
  /// Spreadsheets compress well, so their JSON can be many times the file size: their raw size is
  /// capped before decoding.
  static const int maxSpreadsheetBytes = 5 * 1024 * 1024;

  final ExcelToJsonConverter _excelConverter;
  final AttachmentGuardrail _guardrail;

  DefaultAttachmentFileProcessor([
    this._excelConverter = const ExcelToJsonConverter(),
    AttachmentGuardrail? guardrail,
  ]) : _guardrail = guardrail ?? DefaultAttachmentGuardrail();

  /// Text larger than this can never fit the guardrail's token limit (at most 4 bytes per char in
  /// UTF-8, ~4 chars per token), so it is rejected without being read.
  int get maxTextFileBytes {
    final guardrail = _guardrail;
    final maxTokens = guardrail is DefaultAttachmentGuardrail
        ? guardrail.maxTokensPerFile
        : 32000;
    return maxTokens * 16;
  }

  /// Rejects a file on size alone, before reading or decoding it: doing all that work on the UI
  /// thread only to hit the token limit afterwards froze the window on large attachments.
  void _checkSize(String fileName, AttachmentFileType type, int sizeBytes) {
    final limit = type == AttachmentFileType.excel
        ? maxSpreadsheetBytes
        : maxTextFileBytes;
    if (sizeBytes > limit) {
      throw AttachmentGuardrailException(
        fileName: fileName,
        violationType: GuardrailViolationType.fileTooLarge,
        reason:
            "File '$fileName' is too large to attach: ${(sizeBytes / 1024).ceil()} KB "
            '(maximum ${(limit / 1024).floor()} KB)',
      );
    }
  }

  @override
  Future<AttachedFile> processFile(
    String filePath, {
    bool addToRag = true,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('Attachment file does not exist', filePath);
    }
    final fileName = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : 'file';
    final fileType = AttachmentFileType.fromFileName(fileName);
    if (fileType != AttachmentFileType.unknown) {
      _checkSize(fileName, fileType, await file.length());
    }
    final bytes = await file.readAsBytes();

    return processBytes(
      fileName,
      bytes,
      filePath: filePath,
      addToRag: addToRag,
    );
  }

  @override
  Future<AttachedFile> processBytes(
    String fileName,
    List<int> bytes, {
    String? filePath,
    bool addToRag = true,
  }) async {
    final fileType = AttachmentFileType.fromFileName(fileName);
    if (fileType == AttachmentFileType.unknown) {
      throw UnsupportedError(
        'Unsupported file type for attachment: "$fileName". '
        'Supported formats: .txt, .md, .json, .csv, .xlsx, .xls',
      );
    }

    _checkSize(fileName, fileType, bytes.length);

    final id = 'att-${DateTime.now().millisecondsSinceEpoch}-${bytes.length}';

    if (fileType == AttachmentFileType.excel) {
      // Decoding and JSON-encoding a workbook is CPU-heavy: keep it off the UI isolate.
      final converter = _excelConverter;
      final conversion = await Isolate.run(
        () => converter.convertBytes(fileName, bytes),
      );
      final validation = _guardrail.validate(
        fileName: fileName,
        content: conversion.jsonString,
        sizeBytes: bytes.length,
      );

      if (!validation.isValid) {
        throw AttachmentGuardrailException(
          fileName: fileName,
          violationType: validation.violationType,
          reason: validation.reason ?? 'File violated attachment guardrails',
          estimatedTokens: validation.estimatedTokens,
        );
      }

      final summary =
          '${conversion.summary} • ~${validation.estimatedTokens} tokens';

      return AttachedFile(
        id: id,
        fileName: fileName,
        originalPath: filePath,
        fileType: fileType,
        sizeBytes: bytes.length,
        processedContent: conversion.jsonString,
        summary: summary,
        addToRag: addToRag,
      );
    }

    // Text-based files (.txt, .md, .json, .csv)
    final textContent = await Isolate.run(
      () => utf8.decode(bytes, allowMalformed: true),
    );
    final validation = _guardrail.validate(
      fileName: fileName,
      content: textContent,
      sizeBytes: bytes.length,
    );

    if (!validation.isValid) {
      throw AttachmentGuardrailException(
        fileName: fileName,
        violationType: validation.violationType,
        reason: validation.reason ?? 'File violated attachment guardrails',
        estimatedTokens: validation.estimatedTokens,
      );
    }

    final sizeKb = (bytes.length / 1024).toStringAsFixed(1);
    final lineCount = textContent.split('\n').length;
    final summary =
        '$sizeKb KB • $lineCount ${lineCount == 1 ? 'line' : 'lines'} • ~${validation.estimatedTokens} tokens';

    return AttachedFile(
      id: id,
      fileName: fileName,
      originalPath: filePath,
      fileType: fileType,
      sizeBytes: bytes.length,
      processedContent: textContent,
      summary: summary,
      addToRag: addToRag,
    );
  }
}
