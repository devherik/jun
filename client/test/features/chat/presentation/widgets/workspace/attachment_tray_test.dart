// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/domain/attachment_file.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/workspace/attachment_tray.dart';

void main() {
  group('AttachmentTray Widget Tests', () {
    testWidgets(
      'renders attachment information, badge, token size, and toggle',
      (tester) async {
        bool? toggledValue;
        AttachedFile? targetedFile;
        var previewClicked = false;
        var removeClicked = false;

        const attachment = AttachedFile(
          id: 'test-1',
          fileName: 'quarterly_revenue.xlsx',
          fileType: AttachmentFileType.excel,
          sizeBytes: 15420,
          processedContent: '{"sheets": []}',
          summary: '2 sheets (35 rows)',
          addToRag: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AttachmentTray(
                attachments: const [attachment],
                onToggleRag: (file, val) {
                  targetedFile = file;
                  toggledValue = val;
                },
                onPreview: (file) {
                  targetedFile = file;
                  previewClicked = true;
                },
                onRemove: (file) {
                  targetedFile = file;
                  removeClicked = true;
                },
              ),
            ),
          ),
        );

        expect(find.text('quarterly_revenue.xlsx'), findsOneWidget);
        expect(find.text('JSON Converted'), findsOneWidget);
        expect(find.text('2 sheets (35 rows)'), findsOneWidget);
        expect(find.text('Add to RAG'), findsOneWidget);

        // Verify token size chip is shown to user
        expect(find.textContaining('tokens'), findsWidgets);

        // Check preview button
        final previewButton = find.byIcon(Icons.visibility_outlined);
        expect(previewButton, findsOneWidget);
        await tester.tap(previewButton);
        expect(previewClicked, isTrue);
        expect(targetedFile?.id, equals('test-1'));

        // Check remove button
        final removeButton = find.byIcon(Icons.close);
        expect(removeButton, findsOneWidget);
        await tester.tap(removeButton);
        expect(removeClicked, isTrue);
        expect(targetedFile?.id, equals('test-1'));

        // Check RAG toggle switch/checkbox
        final checkbox = find.byType(Checkbox);
        expect(checkbox, findsOneWidget);
        await tester.tap(checkbox);
        expect(toggledValue, isFalse);
      },
    );

    testWidgets(
      'renders multiple files as distinct blocks with summary header',
      (tester) async {
        const file1 = AttachedFile(
          id: 'file-1',
          fileName: 'notes.md',
          fileType: AttachmentFileType.markdown,
          sizeBytes: 1200,
          processedContent: '# Notes',
          summary: '1.2 KB • 10 lines',
          addToRag: false,
        );

        const file2 = AttachedFile(
          id: 'file-2',
          fileName: 'data.csv',
          fileType: AttachmentFileType.csv,
          sizeBytes: 3400,
          processedContent: 'id,val\n1,100\n2,200',
          summary: '3.4 KB • 3 lines',
          addToRag: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AttachmentTray(
                attachments: const [file1, file2],
                onToggleRag: (file, val) {},
                onPreview: (file) {},
                onRemove: (file) {},
              ),
            ),
          ),
        );

        // Both file names should be visible as blocks
        expect(find.text('notes.md'), findsOneWidget);
        expect(find.text('data.csv'), findsOneWidget);

        // Header summary should show count and total tokens
        expect(find.textContaining('2 files attached'), findsOneWidget);
      },
    );
  });
}
