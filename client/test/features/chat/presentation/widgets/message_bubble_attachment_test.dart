// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/domain/attachment_envelope.dart';
import 'package:jun_client/src/features/chat/domain/attachment_file.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/message_bubble.dart';

void main() {
  group('MessageBubble Attachment Rendering Tests', () {
    testWidgets('renders attachment pill with metadata and RAG badge', (
      tester,
    ) async {
      const content = '''Please examine this budget
<!-- jun_attachment:{"name":"budget.xlsx","type":"excel","size":2048,"rag":true,"summary":"1 sheet (10 rows)"} -->
```attachment:budget.xlsx
{"sheets":[{"name":"Sheet1","rows":[{"Product":"A","Cost":10}]}]}
```''';

      final message = Message(id: 'msg-1', sender: 'USER', content: content);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: MessageBubble(message: message)),
          ),
        ),
      );

      // Verify the prompt text is shown
      expect(find.text('Please examine this budget'), findsOneWidget);

      // Verify attachment pill details
      expect(find.text('budget.xlsx'), findsOneWidget);
      expect(find.text('Indexed in RAG'), findsOneWidget);
      expect(find.text('1 sheet (10 rows)'), findsOneWidget);

      // Initially the attached JSON is collapsed
      expect(find.text('View Attachment'), findsOneWidget);
      expect(find.textContaining('"Product":"A"'), findsNothing);

      // Tap to expand
      await tester.tap(find.text('View Attachment'));
      await tester.pumpAndSettle();

      // Now the content should be visible
      expect(find.text('Hide Attachment'), findsOneWidget);
      expect(find.textContaining('"Product":"A"'), findsOneWidget);
    });

    testWidgets(
      'renders multiple attachments in a single message with independent cards',
      (tester) async {
        const content = '''Please compare these two files:
<!-- jun_attachment:{"name":"data1.csv","type":"csv","size":120,"rag":false,"summary":"3 rows","tokens":30} -->
```attachment:data1.csv
id,val
1,10
```

<!-- jun_attachment:{"name":"data2.json","type":"json","size":250,"rag":true,"summary":"1 object","tokens":62} -->
```attachment:data2.json
{"status": "ok"}
```''';

        final message = Message(
          id: 'msg-multi',
          sender: 'USER',
          content: content,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: MessageBubble(message: message),
              ),
            ),
          ),
        );

        // Verify prompt text
        expect(find.text('Please compare these two files:'), findsOneWidget);

        // Verify both attachments appear
        expect(find.text('data1.csv'), findsOneWidget);
        expect(find.text('data2.json'), findsOneWidget);
        expect(
          find.text('Indexed in RAG'),
          findsOneWidget,
        ); // Only data2 has rag:true

        // Both cards have 'View Attachment' buttons
        expect(find.text('View Attachment'), findsNWidgets(2));
      },
    );

    testWidgets('renders the token estimate of an encoded attached file', (
      tester,
    ) async {
      final file = AttachedFile(
        id: '1',
        fileName: 'report.csv',
        fileType: AttachmentFileType.csv,
        sizeBytes: 8000,
        processedContent: 'x' * 8000, // 8000 chars -> 2000 estimated tokens
        summary: '120 rows',
        addToRag: false,
      );
      final message = Message(
        id: 'msg-1',
        sender: 'USER',
        content: 'Summarize\n\n${AttachmentEnvelope.encodeAttachedFile(file)}',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: MessageBubble(message: message)),
          ),
        ),
      );

      expect(find.text('report.csv'), findsOneWidget);
      expect(find.text('120 rows • ~2.0k tokens'), findsOneWidget);
      expect(find.text('Indexed in RAG'), findsNothing);
    });

    testWidgets('renders standard message when no attachment is present', (
      tester,
    ) async {
      final message = Message(
        id: 'msg-2',
        sender: 'USER',
        content: 'Just a regular question',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: MessageBubble(message: message)),
        ),
      );

      expect(find.text('Just a regular question'), findsOneWidget);
      expect(find.text('View Attachment'), findsNothing);
      expect(find.text('Indexed in RAG'), findsNothing);
    });

    testWidgets(
      'shows the whole Markdown attachment even when it contains code fences (C-B11)',
      (tester) async {
        const doc = '# Setup\n```bash\nmake build\n```\nTHE END OF THE FILE';
        final content =
            'See attached\n\n${AttachmentEnvelope.encode(meta: {'name': 'setup.md', 'type': 'markdown'}, fileName: 'setup.md', content: doc)}';

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: MessageBubble(
                  message: Message(id: 'm', sender: 'USER', content: content),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('View Attachment'));
        await tester.pumpAndSettle();

        // The preview used to stop at the first inner ``` and drop the rest of the file.
        expect(find.textContaining('THE END OF THE FILE'), findsOneWidget);
        expect(find.text('See attached'), findsOneWidget);
      },
    );
  });
}
