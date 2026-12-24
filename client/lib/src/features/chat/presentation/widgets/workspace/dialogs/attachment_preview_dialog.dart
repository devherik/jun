// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/domain/attachment_file.dart';

/// Shows a dialog displaying a preview of the processed attachment content.
void showAttachmentPreviewDialog(
  BuildContext context,
  AttachedFile attachment,
) {
  showDialog<void>(
    context: context,
    builder: (dialogCtx) {
      return AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            Icon(
              attachment.isExcel
                  ? Icons.table_chart_rounded
                  : Icons.description_outlined,
              size: 20,
              color: attachment.isExcel
                  ? const Color(0xFF059669)
                  : JunTheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Preview: ${attachment.fileName}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: JunTheme.textDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Builder(
                    builder: (context) {
                      final tokens = attachment.estimatedTokens;
                      final tokenText = tokens >= 1000
                          ? '~${(tokens / 1000).toStringAsFixed(1)}k tokens'
                          : '~$tokens tokens';
                      final effectiveSummary =
                          attachment.summary != null &&
                              attachment.summary!.isNotEmpty
                          ? (attachment.summary!.contains('tokens')
                                ? attachment.summary!
                                : '${attachment.summary!} • $tokenText')
                          : tokenText;

                      return Text(
                        effectiveSummary,
                        style: const TextStyle(
                          fontSize: 11,
                          color: JunTheme.textMedium,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 600,
          height: 400,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                attachment.processedContent,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  height: 1.45,
                  color: Color(0xFFE2E8F0),
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.copy_rounded, size: 14),
            label: const Text('Copy Content', style: TextStyle(fontSize: 12)),
            onPressed: () {
              Clipboard.setData(
                ClipboardData(text: attachment.processedContent),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Attachment content copied to clipboard'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}
