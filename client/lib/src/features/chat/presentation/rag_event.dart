// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

/// Base class for all RAG BLoC events.
@immutable
abstract class RAGEvent {
  const RAGEvent();
}

/// Dispatched to index a document by name and raw content.
class IndexDocumentEvent extends RAGEvent {
  final String name;
  final String content;

  const IndexDocumentEvent({required this.name, required this.content});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IndexDocumentEvent &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          content == other.content;

  @override
  int get hashCode => name.hashCode ^ content.hashCode;
}

/// Dispatched to wipe the entire RAG SQLite database.
class ClearDocumentsEvent extends RAGEvent {
  const ClearDocumentsEvent();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClearDocumentsEvent && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Dispatched to query and load all indexed documents from persistence.
class LoadDocumentsEvent extends RAGEvent {
  const LoadDocumentsEvent();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoadDocumentsEvent && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Dispatched to remove a specific document and its FTS5 index.
class DeleteDocumentEvent extends RAGEvent {
  final String name;

  const DeleteDocumentEvent({required this.name});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeleteDocumentEvent &&
          runtimeType == other.runtimeType &&
          name == other.name;

  @override
  int get hashCode => name.hashCode;
}
