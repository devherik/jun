// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/utils/result.dart';
import 'package:jun_client/src/features/chat/domain/chat_repository.dart';

import 'rag_event.dart';
import 'rag_state.dart';

/// BLoC class managing RAG local document ingestion state transitions.
class RAGBloc extends Bloc<RAGEvent, RAGState> {
  final ChatRepository _chatRepository;

  RAGBloc({required this._chatRepository}) : super(const RAGInitial()) {
    on<LoadDocumentsEvent>(_onLoadDocuments);
    on<IndexDocumentEvent>(_onIndexDocument);
    on<DeleteDocumentEvent>(_onDeleteDocument);
    on<ClearDocumentsEvent>(_onClearDocuments);
  }

  Future<void> _onLoadDocuments(
    LoadDocumentsEvent event,
    Emitter<RAGState> emit,
  ) async {
    emit(RAGLoading(documents: state.documents));
    final result = await _chatRepository.listDocuments();
    result.when(
      onSuccess: (docs) => emit(RAGLoaded(docs)),
      onFailure: (err) => emit(RAGFailure(err, documents: state.documents)),
    );
  }

  Future<void> _onIndexDocument(
    IndexDocumentEvent event,
    Emitter<RAGState> emit,
  ) async {
    emit(RAGLoading(documents: state.documents));
    final Result<void, Exception> result = await _chatRepository.indexDocument(
      documentName: event.name,
      content: event.content,
    );
    await result.when(
      onSuccess: (_) async {
        final listRes = await _chatRepository.listDocuments();
        final updatedDocs = listRes.when(
          onSuccess: (docs) => docs,
          onFailure: (_) => state.documents,
        );
        emit(
          RAGSuccess(
            'Successfully indexed ${event.name}',
            documents: updatedDocs,
          ),
        );
      },
      onFailure: (err) async =>
          emit(RAGFailure(err, documents: state.documents)),
    );
  }

  Future<void> _onDeleteDocument(
    DeleteDocumentEvent event,
    Emitter<RAGState> emit,
  ) async {
    emit(RAGLoading(documents: state.documents));
    final Result<void, Exception> result = await _chatRepository.deleteDocument(
      event.name,
    );
    await result.when(
      onSuccess: (_) async {
        final listRes = await _chatRepository.listDocuments();
        final updatedDocs = listRes.when(
          onSuccess: (docs) => docs,
          onFailure: (_) =>
              state.documents.where((d) => d.name != event.name).toList(),
        );
        emit(
          RAGSuccess(
            'Successfully deleted ${event.name}',
            documents: updatedDocs,
          ),
        );
      },
      onFailure: (err) async =>
          emit(RAGFailure(err, documents: state.documents)),
    );
  }

  Future<void> _onClearDocuments(
    ClearDocumentsEvent event,
    Emitter<RAGState> emit,
  ) async {
    emit(RAGLoading(documents: state.documents));
    final Result<void, Exception> result = await _chatRepository
        .clearDocuments();
    result.when(
      onSuccess: (_) => emit(
        const RAGSuccess(
          'Successfully cleared indexed documents',
          documents: [],
        ),
      ),
      onFailure: (err) => emit(RAGFailure(err, documents: state.documents)),
    );
  }
}
