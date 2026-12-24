// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:jun_client/src/core/theme/theme.dart';

import 'attach_snippet_dialog.dart';
import 'index_document_dialog.dart';

/// Shows a bottom sheet with context attachment and RAG indexing options.
void showAttachmentMenuSheet(
  BuildContext context, {
  required ValueChanged<String> onSnippetFormatted,
  VoidCallback? onAttachFile,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetCtx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.attach_file, size: 18, color: JunTheme.primary),
                  SizedBox(width: 8),
                  Text(
                    'Attach Context or Ingest File',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: JunTheme.textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (onAttachFile != null)
                ListTile(
                  leading: const Icon(
                    Icons.upload_file_outlined,
                    color: Color(0xFF059669),
                  ),
                  title: const Text(
                    'Attach File (.txt, .md, .xlsx, .json, .csv)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Select a document or spreadsheet to attach (spreadsheets converted to semantic JSON)',
                    style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    onAttachFile();
                  },
                ),
              ListTile(
                leading: const Icon(
                  Icons.note_add_outlined,
                  color: JunTheme.primary,
                ),
                title: const Text(
                  'Attach Text Snippet to Prompt',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Append markdown context block directly into this message',
                  style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  showAttachSnippetDialog(
                    context,
                    onSnippetFormatted: onSnippetFormatted,
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.auto_stories_outlined,
                  color: Colors.indigo,
                ),
                title: const Text(
                  'Index Document into RAG Memory',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Add document chunks to SQLite FTS5 for automatic retrieval',
                  style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  showIndexDocumentDialog(context);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
