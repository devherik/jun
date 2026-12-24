// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/src/core/utils/result.dart';
import 'package:jun_client/src/features/chat/domain/chat_repository.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/rag_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/rag_event.dart';
import 'package:jun_client/src/features/chat/presentation/rag_state.dart';

class MockChatRepository extends Mock implements ChatRepository {}

void main() {
  group('RAGBloc Tests', () {
    late MockChatRepository mockRepository;
    late RAGBloc ragBloc;

    setUp(() {
      mockRepository = MockChatRepository();
      ragBloc = RAGBloc(chatRepository: mockRepository);
    });

    tearDown(() {
      ragBloc.close();
    });

    test('initial state should be RAGInitial', () {
      expect(ragBloc.state, equals(const RAGInitial()));
    });

    final testDoc = IndexedDocument(
      name: 'doc.txt',
      chunkCount: 2,
      createdAt: '2026-09-07 12:00:00',
    );

    blocTest<RAGBloc, RAGState>(
      'emits [RAGLoading, RAGLoaded] when LoadDocumentsEvent succeeds',
      build: () {
        when(() => mockRepository.listDocuments())
            .thenAnswer((_) async => Success([testDoc]));
        return ragBloc;
      },
      act: (bloc) => bloc.add(const LoadDocumentsEvent()),
      expect: () => [
        const RAGLoading(),
        RAGLoaded([testDoc]),
      ],
    );

    blocTest<RAGBloc, RAGState>(
      'emits [RAGLoading, RAGSuccess] with updated documents when IndexDocumentEvent succeeds',
      build: () {
        when(
          () => mockRepository.indexDocument(
            documentName: 'doc.txt',
            content: 'hello data',
          ),
        ).thenAnswer((_) async => const Success(null));
        when(() => mockRepository.listDocuments())
            .thenAnswer((_) async => Success([testDoc]));
        return ragBloc;
      },
      act: (bloc) => bloc.add(
        const IndexDocumentEvent(name: 'doc.txt', content: 'hello data'),
      ),
      expect: () => [
        const RAGLoading(),
        RAGSuccess('Successfully indexed doc.txt', documents: [testDoc]),
      ],
    );

    blocTest<RAGBloc, RAGState>(
      'emits [RAGLoading, RAGFailure] when IndexDocumentEvent fails',
      build: () {
        when(
          () => mockRepository.indexDocument(
            documentName: 'doc.txt',
            content: 'hello data',
          ),
        ).thenAnswer((_) async => Failure(Exception('indexing failed')));
        return ragBloc;
      },
      act: (bloc) => bloc.add(
        const IndexDocumentEvent(name: 'doc.txt', content: 'hello data'),
      ),
      expect: () => [const RAGLoading(), isA<RAGFailure>()],
    );

    blocTest<RAGBloc, RAGState>(
      'emits [RAGLoading, RAGSuccess] when DeleteDocumentEvent succeeds',
      build: () {
        when(() => mockRepository.deleteDocument('doc.txt'))
            .thenAnswer((_) async => const Success(null));
        when(() => mockRepository.listDocuments())
            .thenAnswer((_) async => const Success([]));
        return ragBloc;
      },
      seed: () => RAGLoaded([testDoc]),
      act: (bloc) => bloc.add(const DeleteDocumentEvent(name: 'doc.txt')),
      expect: () => [
        RAGLoading(documents: [testDoc]),
        const RAGSuccess('Successfully deleted doc.txt', documents: []),
      ],
    );

    blocTest<RAGBloc, RAGState>(
      'emits [RAGLoading, RAGSuccess] when ClearDocumentsEvent succeeds',
      build: () {
        when(() => mockRepository.clearDocuments())
            .thenAnswer((_) async => const Success(null));
        return ragBloc;
      },
      seed: () => RAGLoaded([testDoc]),
      act: (bloc) => bloc.add(const ClearDocumentsEvent()),
      expect: () => [
        RAGLoading(documents: [testDoc]),
        const RAGSuccess(
          'Successfully cleared indexed documents',
          documents: [],
        ),
      ],
    );
  });
}
