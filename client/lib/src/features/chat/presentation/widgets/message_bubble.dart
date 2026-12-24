// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';

import '../../domain/tool_execution_step.dart';
import 'secondary_thoughts_card.dart';
import '../../domain/attachment_envelope.dart';

/// Encapsulates message bubble layout, markdown formatting, secondary thoughts, and action tags.
class MessageBubble extends StatelessWidget {
  final Message message;
  final List<ToolExecutionStep> toolSteps;
  final bool isTempStreaming;
  final bool showSecondaryThoughts;

  const MessageBubble({
    super.key,
    required this.message,
    this.toolSteps = const [],
    this.isTempStreaming = false,
    this.showSecondaryThoughts = true,
  });

  MarkdownStyleSheet _buildMarkdownStyle(BuildContext context, bool isUser) {
    final baseTextColor = isUser ? JunTheme.textDark : JunTheme.textDark;

    return MarkdownStyleSheet(
      p: GoogleFonts.inter(fontSize: 14, height: 1.6, color: baseTextColor),
      h1: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: baseTextColor,
        height: 1.4,
      ),
      h2: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: baseTextColor,
        height: 1.4,
      ),
      h3: GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: baseTextColor,
        height: 1.4,
      ),
      strong: GoogleFonts.inter(
        fontWeight: FontWeight.w600,
        color: baseTextColor,
      ),
      em: GoogleFonts.inter(fontStyle: FontStyle.italic, color: baseTextColor),
      code: GoogleFonts.jetBrainsMono(
        fontSize: 12.5,
        color: isUser ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
        backgroundColor: isUser
            ? const Color(0xFFE2E8F0)
            : const Color(0xFF1E293B),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      codeblockDecoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      blockquote: GoogleFonts.inter(
        fontSize: 13.5,
        fontStyle: FontStyle.italic,
        color: JunTheme.textMedium,
      ),
      blockquotePadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      blockquoteDecoration: const BoxDecoration(
        border: Border(left: BorderSide(color: JunTheme.primary, width: 3)),
        color: JunTheme.bgCanvas,
      ),
      listBullet: GoogleFonts.inter(
        color: JunTheme.primary,
        fontWeight: FontWeight.bold,
      ),
      tableBorder: TableBorder.all(
        color: JunTheme.border,
        borderRadius: BorderRadius.circular(4),
      ),
      tableHead: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: baseTextColor,
      ),
      tableBody: GoogleFonts.inter(fontSize: 13, color: baseTextColor),
      a: const TextStyle(
        color: JunTheme.primary,
        decoration: TextDecoration.underline,
      ),
    );
  }

  void _copyToClipboard(BuildContext context) {
    Clipboard.setData(ClipboardData(text: message.content));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Message copied to clipboard'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUser = message.sender == 'USER';

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            // Agent Natural River Emblem
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: JunTheme.primaryLight,
                border: Border.all(
                  color: JunTheme.primary.withValues(alpha: 0.2),
                ),
              ),
              child: const Icon(
                Icons.water_drop_outlined,
                color: JunTheme.primary,
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(16),
              constraints: const BoxConstraints(maxWidth: 720),
              decoration: BoxDecoration(
                color: isUser ? const Color(0xFFF0F3F1) : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(14),
                  topRight: const Radius.circular(14),
                  bottomLeft: isUser
                      ? const Radius.circular(14)
                      : const Radius.circular(4),
                  bottomRight: isUser
                      ? const Radius.circular(4)
                      : const Radius.circular(14),
                ),
                border: isUser ? null : Border.all(color: JunTheme.border),
                boxShadow: isUser ? null : JunTheme.softShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isUser &&
                      toolSteps.isNotEmpty &&
                      showSecondaryThoughts) ...[
                    SecondaryThoughtsCard(
                      toolSteps: toolSteps,
                      isStreaming: isTempStreaming,
                      initiallyExpanded: isTempStreaming,
                    ),
                  ],
                  if (message.content.isNotEmpty) ...[
                    Builder(
                      builder: (context) {
                        final parsed = AttachmentEnvelope.parse(
                          message.content,
                        );
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final att in parsed.attachments)
                              _AttachmentMessageCard(
                                fileName: att.fileName,
                                summary: att.summary,
                                isRagIndexed: att.isRagIndexed,
                                isExcel: att.isExcel,
                                tokens: att.estimatedTokens,
                                content: att.trimmedContent,
                              ),
                            if (parsed.userText.isNotEmpty)
                              MarkdownBody(
                                data: parsed.userText,
                                selectable: true,
                                imageBuilder: _blockedImageBuilder,
                                styleSheet: _buildMarkdownStyle(
                                  context,
                                  isUser,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ] else if (isTempStreaming && toolSteps.isNotEmpty) ...[
                    Text(
                      'Thoughts are flowing quietly...',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: JunTheme.textMedium,
                      ),
                    ),
                  ],
                  if (!isUser && !isTempStreaming) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    // Actions and copy button
                    Row(
                      children: [
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, size: 14),
                          tooltip: 'Copy message',
                          color: JunTheme.textLight,
                          onPressed: () => _copyToClipboard(context),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(4),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 12),
            CircleAvatar(
              radius: 16,
              backgroundColor: JunTheme.primaryLight.withValues(alpha: 0.6),
              child: const Icon(
                Icons.person_outline,
                size: 16,
                color: JunTheme.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Replaces every markdown image with its alt text and never loads the source.
///
/// Message content comes from the model, which can be steered by RAG documents
/// or MCP tool output. Fetching `![](https://host/?d=<secret>)` would send data
/// out with no approval, and the default builder also reads local files, so
/// no image source is trusted.
Widget _blockedImageBuilder(Uri uri, String? title, String? alt) {
  final label = (alt == null || alt.trim().isEmpty) ? 'image' : alt.trim();
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(
        Icons.image_not_supported_outlined,
        size: 14,
        color: JunTheme.textLight,
      ),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          'Image not loaded: $label',
          style: GoogleFonts.inter(fontSize: 12.5, color: JunTheme.textMedium),
        ),
      ),
    ],
  );
}

class _AttachmentMessageCard extends StatefulWidget {
  final String fileName;
  final String? summary;
  final bool isRagIndexed;
  final bool isExcel;
  final int? tokens;
  final String? content;

  const _AttachmentMessageCard({
    required this.fileName,
    this.summary,
    required this.isRagIndexed,
    required this.isExcel,
    this.tokens,
    this.content,
  });

  @override
  State<_AttachmentMessageCard> createState() => _AttachmentMessageCardState();
}

class _AttachmentMessageCardState extends State<_AttachmentMessageCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final isExcel = widget.isExcel;
    final accentColor = isExcel ? const Color(0xFF059669) : JunTheme.primary;
    final bgTint = isExcel ? const Color(0xFFECFDF5) : Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bgTint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isExcel ? const Color(0xFFA7F3D0) : JunTheme.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Icon(
                  isExcel
                      ? Icons.table_chart_rounded
                      : Icons.description_outlined,
                  size: 16,
                  color: accentColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.fileName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: JunTheme.textDark,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Builder(
                        builder: (context) {
                          var effectiveSummary = widget.summary;
                          if (widget.tokens != null &&
                              (effectiveSummary == null ||
                                  !effectiveSummary.contains('tokens'))) {
                            final tokenText = widget.tokens! >= 1000
                                ? '~${(widget.tokens! / 1000).toStringAsFixed(1)}k tokens'
                                : '~${widget.tokens} tokens';
                            effectiveSummary =
                                effectiveSummary != null &&
                                    effectiveSummary.isNotEmpty
                                ? '$effectiveSummary • $tokenText'
                                : tokenText;
                          }

                          if (effectiveSummary == null ||
                              effectiveSummary.isEmpty) {
                            return const SizedBox.shrink();
                          }

                          return Text(
                            effectiveSummary,
                            style: const TextStyle(
                              fontSize: 10,
                              color: JunTheme.textMedium,
                            ),
                            overflow: TextOverflow.ellipsis,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                if (widget.isRagIndexed) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1FAE5),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: const Color(0xFF6EE7B7)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_stories_outlined,
                          size: 10,
                          color: Color(0xFF065F46),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Indexed in RAG',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF065F46),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (widget.content != null && widget.content!.isNotEmpty)
                  InkWell(
                    onTap: () => setState(() => _expanded = !_expanded),
                    borderRadius: BorderRadius.circular(4),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _expanded ? 'Hide Attachment' : 'View Attachment',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: JunTheme.primary,
                            ),
                          ),
                          Icon(
                            _expanded
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            size: 14,
                            color: JunTheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_expanded && widget.content != null)
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 220),
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(6),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  widget.content!,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: Color(0xFFE2E8F0),
                    height: 1.4,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
