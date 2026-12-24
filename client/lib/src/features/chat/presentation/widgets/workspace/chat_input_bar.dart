// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/presentation/attachment_cubit.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/rag_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/rag_event.dart';

import 'attachment_tray.dart';
import 'dialogs/attachment_menu_sheet.dart';
import 'dialogs/attachment_preview_dialog.dart';
import 'dialogs/tool_mention_sheet.dart';

/// Renders the bottom message input bar with text field, markdown formatting helpers, send trigger, and accessory buttons.
class ChatInputBar extends StatefulWidget {
  final bool isStreaming;

  const ChatInputBar({super.key, required this.isStreaming});

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final TextEditingController _messageController = TextEditingController();
  late final FocusNode _focusNode = FocusNode(onKeyEvent: _handleKeyEvent);

  @override
  void dispose() {
    _messageController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      final isEnter =
          event.logicalKey == LogicalKeyboardKey.enter ||
          event.logicalKey == LogicalKeyboardKey.numpadEnter;

      if (isEnter) {
        final isModifierPressed =
            HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed ||
            HardwareKeyboard.instance.isShiftPressed;

        if (isModifierPressed) {
          _insertTag('\n');
          return KeyEventResult.handled;
        } else {
          _submitMessage();
          return KeyEventResult.handled;
        }
      }
    }
    return KeyEventResult.ignored;
  }

  void _insertTag(String tag) {
    final text = _messageController.text;
    final selection = _messageController.selection;
    if (selection.start >= 0 && selection.end >= 0) {
      final newText = text.replaceRange(selection.start, selection.end, tag);
      _messageController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(
          offset: selection.start + tag.length,
        ),
      );
    } else {
      _messageController.text = '$text$tag';
      _messageController.selection = TextSelection.collapsed(
        offset: _messageController.text.length,
      );
    }
  }

  void _wrapSelection(String prefix, String suffix, [String defaultText = '']) {
    final text = _messageController.text;
    final selection = _messageController.selection;
    if (selection.start >= 0 &&
        selection.end >= 0 &&
        selection.start != selection.end) {
      final selectedText = text.substring(selection.start, selection.end);
      final newText = text.replaceRange(
        selection.start,
        selection.end,
        '$prefix$selectedText$suffix',
      );
      _messageController.value = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: selection.start + prefix.length,
          extentOffset: selection.end + prefix.length,
        ),
      );
    } else {
      final insertion = '$prefix$defaultText$suffix';
      final offset = selection.start >= 0 ? selection.start : text.length;
      final newText = text.replaceRange(offset, offset, insertion);
      _messageController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(
          offset: offset + prefix.length + defaultText.length,
        ),
      );
    }
  }

  void _insertCodeBlock() {
    _wrapSelection('\n```\n', '\n```\n', '');
  }

  void _insertBold() {
    _wrapSelection('**', '**', 'bold');
  }

  void _insertBulletList() {
    _insertTag('\n- ');
  }

  Future<void> _pickAttachmentFile() async {
    // Read before awaiting: the picker can stay open long enough for this widget to go away.
    final attachments = context.read<AttachmentCubit>();
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'md', 'json', 'csv', 'xlsx', 'xls'],
      );
      if (files.isEmpty) return;

      // Processing, deduplication and guardrail rejections live in AttachmentCubit; rejections
      // surface through the BlocListener in build.
      final picked = <PickedAttachment>[];
      for (final file in files) {
        final path = file.path;
        picked.add(
          PickedAttachment(
            name: file.name,
            path: path,
            bytes: path == null ? await file.readAsBytes() : null,
          ),
        );
      }
      await attachments.addFiles(picked);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error attaching file: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  void _submitMessage() {
    final selectedModel = context.read<ConfigBloc>().state.selectedModel;
    if (widget.isStreaming || selectedModel == null || selectedModel.isEmpty) {
      return;
    }

    final message = context.read<AttachmentCubit>().composeAndClear(
      _messageController.text,
    );
    if (message == null) return;

    for (final file in message.ragAttachments) {
      context.read<RAGBloc>().add(
        IndexDocumentEvent(name: file.fileName, content: file.processedContent),
      );
    }
    _messageController.clear();

    context.read<ChatBloc>().add(
      SendMessage(
        content: message.content,
        modelOverride: selectedModel,
        agent: message.agent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedModel = context.watch<ConfigBloc>().state.selectedModel;
    final isModelSelected = selectedModel != null && selectedModel.isNotEmpty;
    final isInputBlocked = !isModelSelected || widget.isStreaming;
    final attachments = context.watch<AttachmentCubit>();
    final attachmentState = attachments.state;

    return BlocListener<AttachmentCubit, AttachmentState>(
      // A new batch replaces the rejections list; toggles keep the same instance.
      listenWhen: (previous, current) =>
          current.rejections.isNotEmpty &&
          !identical(previous.rejections, current.rejections),
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Attachment Guardrail Alert:\n${state.rejections.join('\n')}',
            ),
            backgroundColor: const Color(0xFFDC2626),
            duration: const Duration(seconds: 5),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        color: Colors.white,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: JunTheme.border),
            borderRadius: BorderRadius.circular(14),
            boxShadow: JunTheme.softShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pending attachment processing indicator
                if (attachmentState.isProcessing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: const [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: JunTheme.primary,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Processing attachment (converting spreadsheets if applicable)...',
                          style: TextStyle(
                            fontSize: 11,
                            color: JunTheme.textMedium,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Active Attachment Tray
                if (attachmentState.attachments.isNotEmpty)
                  AttachmentTray(
                    attachments: attachmentState.attachments,
                    onToggleRag: attachments.toggleRag,
                    onPreview: (file) =>
                        showAttachmentPreviewDialog(context, file),
                    onRemove: attachments.remove,
                    onClearAll: attachments.clear,
                  ),

                // Message multiline input field
                TextField(
                  controller: _messageController,
                  focusNode: _focusNode,
                  enabled: isModelSelected,
                  maxLines: 8,
                  minLines: 1,
                  decoration: InputDecoration(
                    hintText: isModelSelected
                        ? 'Type your message (Enter to send, Ctrl+Enter for newline)...'
                        : 'Select an active model to start chatting...',
                    border: InputBorder.none,
                    isDense: true,
                    hintStyle: const TextStyle(
                      color: JunTheme.textLight,
                      fontSize: 13.5,
                    ),
                  ),
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: JunTheme.textDark,
                    height: 1.45,
                  ),
                  onSubmitted: (_) => _submitMessage(),
                ),
                const SizedBox(height: 8),
                // Bottom Action & Toolbar row
                Row(
                  children: [
                    // Attachment trigger
                    IconButton(
                      icon: const Icon(Icons.attach_file, size: 18),
                      tooltip: 'Attach context or index file',
                      onPressed: () => showAttachmentMenuSheet(
                        context,
                        onSnippetFormatted: _insertTag,
                        onAttachFile: _pickAttachmentFile,
                      ),
                      color: JunTheme.textMedium,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                    ),
                    const SizedBox(width: 4),
                    // Tool Mention (@tool)
                    IconButton(
                      icon: const Icon(Icons.alternate_email, size: 18),
                      tooltip: 'Mention tool (@tool)',
                      onPressed: () => showToolMentionSheet(
                        context,
                        onToolSelected: _insertTag,
                      ),
                      color: JunTheme.textMedium,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                    ),
                    const SizedBox(width: 4),
                    // Code block markdown
                    IconButton(
                      icon: const Icon(Icons.code, size: 18),
                      tooltip: 'Insert code block (```)',
                      onPressed: _insertCodeBlock,
                      color: JunTheme.textMedium,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                    ),
                    const SizedBox(width: 4),
                    // Bold markdown
                    IconButton(
                      icon: const Icon(Icons.format_bold, size: 18),
                      tooltip: 'Bold (**text**)',
                      onPressed: _insertBold,
                      color: JunTheme.textMedium,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                    ),
                    const SizedBox(width: 4),
                    // Bullet list markdown
                    IconButton(
                      icon: const Icon(Icons.format_list_bulleted, size: 18),
                      tooltip: 'Bulleted list (- item)',
                      onPressed: _insertBulletList,
                      color: JunTheme.textMedium,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                    ),
                    const Spacer(),
                    const SizedBox(width: 10),
                    // Send Button
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: isInputBlocked
                          ? JunTheme.textLight
                          : JunTheme.primary,
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_upward,
                          color: Colors.white,
                          size: 16,
                        ),
                        tooltip: !isModelSelected
                            ? 'Please select or configure an active model'
                            : (widget.isStreaming
                                  ? 'Streaming response...'
                                  : 'Send message'),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: isInputBlocked ? null : _submitMessage,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
