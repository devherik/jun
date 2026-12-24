// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/domain/attachment_file.dart';

/// Renders attached files as modular blocks above the message input field.
class AttachmentTray extends StatelessWidget {
  final List<AttachedFile> attachments;
  final void Function(AttachedFile file, bool val) onToggleRag;
  final void Function(AttachedFile file) onPreview;
  final void Function(AttachedFile file) onRemove;
  final VoidCallback? onClearAll;

  const AttachmentTray({
    super.key,
    required this.attachments,
    required this.onToggleRag,
    required this.onPreview,
    required this.onRemove,
    this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) {
      return const SizedBox.shrink();
    }

    final totalTokens = attachments.fold<int>(
      0,
      (sum, item) => sum + item.estimatedTokens,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: JunTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header showing multi-file aggregate summary and clear trigger
          if (attachments.length > 1) ...[
            Row(
              children: [
                const Icon(
                  Icons.attachment_rounded,
                  size: 14,
                  color: JunTheme.textMedium,
                ),
                const SizedBox(width: 6),
                Text(
                  '${attachments.length} files attached • ~$totalTokens estimated tokens total',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: JunTheme.textDark,
                  ),
                ),
                const Spacer(),
                if (onClearAll != null)
                  InkWell(
                    onTap: onClearAll,
                    borderRadius: BorderRadius.circular(4),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        'Remove All',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          // Modular block layout for attached files
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: attachments.map((file) {
              return _AttachmentBlock(
                attachment: file,
                onToggleRag: (val) => onToggleRag(file, val),
                onPreview: () => onPreview(file),
                onRemove: () => onRemove(file),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// A compact modular card block representing an individual attached file.
class _AttachmentBlock extends StatelessWidget {
  final AttachedFile attachment;
  final ValueChanged<bool> onToggleRag;
  final VoidCallback onPreview;
  final VoidCallback onRemove;

  const _AttachmentBlock({
    required this.attachment,
    required this.onToggleRag,
    required this.onPreview,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isExcel = attachment.isExcel;
    final accentColor = isExcel ? const Color(0xFF059669) : JunTheme.primary;
    final bgTint = isExcel
        ? const Color(0xFFECFDF5)
        : JunTheme.primaryLight.withValues(alpha: 0.25);
    final borderColor = isExcel
        ? const Color(0xFFA7F3D0)
        : JunTheme.primary.withValues(alpha: 0.25);

    final tokens = attachment.estimatedTokens;
    final tokenDisplay = tokens >= 1000
        ? '~${(tokens / 1000).toStringAsFixed(1)}k tokens'
        : '~$tokens tokens';

    return Container(
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 280),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top Row: File icon, name, and remove button
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: bgTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isExcel
                      ? Icons.table_chart_rounded
                      : (attachment.fileType == AttachmentFileType.markdown
                            ? Icons.text_snippet_outlined
                            : Icons.description_outlined),
                  size: 13,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  attachment.fileName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: JunTheme.textDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 14),
                tooltip: 'Remove',
                color: JunTheme.textMedium,
                splashRadius: 14,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Metadata & Token Size Badge Row
          Row(
            children: [
              // Type Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: isExcel
                      ? const Color(0xFFD1FAE5)
                      : Colors.indigo.shade50,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: isExcel
                        ? const Color(0xFF6EE7B7)
                        : Colors.indigo.shade200,
                  ),
                ),
                child: Text(
                  isExcel
                      ? 'JSON Converted'
                      : (attachment.fileType == AttachmentFileType.markdown
                            ? 'Markdown'
                            : (attachment.fileType == AttachmentFileType.json
                                  ? 'JSON'
                                  : (attachment.fileType ==
                                            AttachmentFileType.csv
                                        ? 'CSV'
                                        : 'Text'))),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: isExcel
                        ? const Color(0xFF065F46)
                        : Colors.indigo.shade800,
                  ),
                ),
              ),
              const SizedBox(width: 5),

              // Estimated Token Size Badge (shown to user)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.data_object,
                      size: 9,
                      color: JunTheme.textMedium,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      tokenDisplay,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: JunTheme.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (attachment.summary != null && attachment.summary!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              attachment.summary!,
              style: const TextStyle(fontSize: 10, color: JunTheme.textMedium),
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 6),

          // Bottom Action Row: Add to RAG toggle + Preview trigger
          Row(
            children: [
              Tooltip(
                message: 'Index into SQLite RAG memory for persistent search',
                child: InkWell(
                  onTap: () => onToggleRag(!attachment.addToRag),
                  borderRadius: BorderRadius.circular(4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: Checkbox(
                          value: attachment.addToRag,
                          onChanged: (val) => onToggleRag(val ?? true),
                          activeColor: JunTheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(3),
                          ),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Add to RAG',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: JunTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.visibility_outlined, size: 14),
                tooltip: 'Preview processed content',
                color: JunTheme.textMedium,
                splashRadius: 14,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                onPressed: onPreview,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
