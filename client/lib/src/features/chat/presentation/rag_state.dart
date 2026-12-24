// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

import '../domain/entities/entities.dart';

/// Base class for all RAG BLoC states.
@immutable
abstract class RAGState {
  final List<IndexedDocument> documents;

  const RAGState({this.documents = const []});
}

/// Initial resting state.
class RAGInitial extends RAGState {
  const RAGInitial({super.documents = const []});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RAGInitial &&
          runtimeType == other.runtimeType &&
          listEquals(documents, other.documents);

  @override
  int get hashCode => runtimeType.hashCode ^ Object.hashAll(documents);
}

/// RAG indexing or transaction in progress state.
class RAGLoading extends RAGState {
  const RAGLoading({super.documents = const []});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RAGLoading &&
          runtimeType == other.runtimeType &&
          listEquals(documents, other.documents);

  @override
  int get hashCode => runtimeType.hashCode ^ Object.hashAll(documents);
}

/// Successfully loaded indexed documents resting state.
class RAGLoaded extends RAGState {
  const RAGLoaded(List<IndexedDocument> documents)
    : super(documents: documents);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RAGLoaded &&
          runtimeType == other.runtimeType &&
          listEquals(documents, other.documents);

  @override
  int get hashCode => runtimeType.hashCode ^ Object.hashAll(documents);
}

/// Successful indexing/clearing/deleting transaction complete state.
class RAGSuccess extends RAGState {
  final String message;

  const RAGSuccess(this.message, {super.documents = const []});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RAGSuccess &&
          runtimeType == other.runtimeType &&
          message == other.message &&
          listEquals(documents, other.documents);

  @override
  int get hashCode => message.hashCode ^ Object.hashAll(documents);
}

/// RAG indexing transaction failed state.
class RAGFailure extends RAGState {
  final Exception error;

  const RAGFailure(this.error, {super.documents = const []});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RAGFailure &&
          runtimeType == other.runtimeType &&
          error == other.error &&
          listEquals(documents, other.documents);

  @override
  int get hashCode => error.hashCode ^ Object.hashAll(documents);
}
