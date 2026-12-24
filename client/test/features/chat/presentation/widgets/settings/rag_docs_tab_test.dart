// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/features/chat/presentation/rag_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/rag_event.dart';
import 'package:jun_client/src/features/chat/presentation/rag_state.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/settings/rag_docs_tab.dart';

class MockRAGBloc extends Mock implements RAGBloc {}

void main() {
  late MockRAGBloc mockRAGBloc;

  setUp(() {
    mockRAGBloc = MockRAGBloc();
    when(() => mockRAGBloc.stream).thenAnswer((_) => const Stream.empty());
  });

  Widget buildSubject({required RAGState state}) {
    when(() => mockRAGBloc.state).thenReturn(state);

    return MaterialApp(
      home: Scaffold(
        body: BlocProvider<RAGBloc>.value(
          value: mockRAGBloc,
          child: const RagDocsTab(state: ConfigState()),
        ),
      ),
    );
  }

  group('RagDocsTab Widget Tests', () {
    testWidgets('renders empty state when no documents are indexed', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(state: const RAGLoaded([])));
      await tester.pumpAndSettle();

      expect(find.text('No documents indexed yet'), findsOneWidget);
      expect(find.text('api_endpoints.md'), findsNothing);
      expect(find.text('weather_service.dart'), findsNothing);
      expect(find.text('deployment_guide.txt'), findsNothing);
      expect(find.text('Clear All'), findsNothing);
    });

    testWidgets('renders real documents from BLoC state', (tester) async {
      final docs = [
        IndexedDocument(
          name: 'system_architecture.md',
          chunkCount: 5,
          createdAt: '2026-09-07',
        ),
        IndexedDocument(
          name: 'notes.txt',
          chunkCount: 1,
          createdAt: '2026-09-07',
        ),
      ];

      await tester.pumpWidget(buildSubject(state: RAGLoaded(docs)));
      await tester.pumpAndSettle();

      expect(find.text('system_architecture.md'), findsOneWidget);
      expect(find.text('notes.txt'), findsOneWidget);
      expect(find.text('5 chunks • 2026-09-07'), findsOneWidget);
      expect(find.text('1 chunk • 2026-09-07'), findsOneWidget);
      expect(find.text('No documents indexed yet'), findsNothing);
      expect(find.text('Clear All'), findsOneWidget);
    });

    testWidgets('clicking delete button dispatches DeleteDocumentEvent', (
      tester,
    ) async {
      final docs = [
        IndexedDocument(
          name: 'to_delete.txt',
          chunkCount: 3,
          createdAt: '2026-09-07',
        ),
      ];

      await tester.pumpWidget(buildSubject(state: RAGLoaded(docs)));
      await tester.pumpAndSettle();

      final deleteBtn = find.byTooltip('Delete document');
      expect(deleteBtn, findsOneWidget);

      await tester.tap(deleteBtn);
      await tester.pump();

      verify(
        () => mockRAGBloc.add(const DeleteDocumentEvent(name: 'to_delete.txt')),
      ).called(1);
    });

    testWidgets('clicking Clear All dispatches ClearDocumentsEvent', (
      tester,
    ) async {
      final docs = [
        IndexedDocument(
          name: 'doc1.md',
          chunkCount: 2,
          createdAt: '2026-09-07',
        ),
      ];

      await tester.pumpWidget(buildSubject(state: RAGLoaded(docs)));
      await tester.pumpAndSettle();

      final clearAllBtn = find.text('Clear All');
      expect(clearAllBtn, findsOneWidget);

      await tester.tap(clearAllBtn);
      await tester.pump();

      verify(() => mockRAGBloc.add(const ClearDocumentsEvent())).called(1);
    });
  });
}
