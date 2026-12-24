// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

/// Enum representing the recognized categories of attached files.
enum AttachmentFileType {
  text,
  markdown,
  json,
  csv,
  excel,
  unknown;

  static AttachmentFileType fromFileName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.xlsx') || lower.endsWith('.xls')) {
      return AttachmentFileType.excel;
    } else if (lower.endsWith('.md') || lower.endsWith('.markdown')) {
      return AttachmentFileType.markdown;
    } else if (lower.endsWith('.json')) {
      return AttachmentFileType.json;
    } else if (lower.endsWith('.csv')) {
      return AttachmentFileType.csv;
    } else if (lower.endsWith('.txt')) {
      return AttachmentFileType.text;
    }
    return AttachmentFileType.unknown;
  }
}

/// Represents an attached file processed for chat inclusion and optional RAG indexing.
@immutable
class AttachedFile {
  final String id;
  final String fileName;
  final String? originalPath;
  final AttachmentFileType fileType;
  final int sizeBytes;
  final String processedContent;
  final String? summary;
  final bool addToRag;

  const AttachedFile({
    required this.id,
    required this.fileName,
    this.originalPath,
    required this.fileType,
    required this.sizeBytes,
    required this.processedContent,
    this.summary,
    this.addToRag = true,
  });

  bool get isExcel => fileType == AttachmentFileType.excel;

  /// Estimated token count using heuristic (raw text length / 4).
  int get estimatedTokens => (processedContent.length / 4).ceil();

  AttachedFile copyWith({
    String? id,
    String? fileName,
    String? originalPath,
    AttachmentFileType? fileType,
    int? sizeBytes,
    String? processedContent,
    String? summary,
    bool? addToRag,
  }) {
    return AttachedFile(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      originalPath: originalPath ?? this.originalPath,
      fileType: fileType ?? this.fileType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      processedContent: processedContent ?? this.processedContent,
      summary: summary ?? this.summary,
      addToRag: addToRag ?? this.addToRag,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AttachedFile &&
        other.id == id &&
        other.fileName == fileName &&
        other.originalPath == originalPath &&
        other.fileType == fileType &&
        other.sizeBytes == sizeBytes &&
        other.processedContent == processedContent &&
        other.summary == summary &&
        other.addToRag == addToRag;
  }

  @override
  int get hashCode => Object.hash(
    id,
    fileName,
    originalPath,
    fileType,
    sizeBytes,
    processedContent,
    summary,
    addToRag,
  );
}
