// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'attachment_envelope.dart';
import 'attachment_file.dart';
import 'entities/entities.dart';

/// A user message ready to send to the agent.
class ComposedMessage {
  /// The prompt: the user's text followed by one envelope per attachment.
  final String content;
  final Agent agent;

  /// Attachments the user asked to also index into RAG, in attachment order. Indexing them is
  /// the caller's job; composing a message has no side effects.
  final List<AttachedFile> ragAttachments;

  const ComposedMessage({
    required this.content,
    required this.agent,
    this.ragAttachments = const [],
  });
}

/// Builds the prompt for a user message and its attachments.
class ComposeMessageWithAttachments {
  const ComposeMessageWithAttachments();

  /// The agent every chat message is sent to.
  static const defaultAgent = Agent(id: 'react-agent', name: 'ReAct Agent');

  static const singleAttachmentPrompt = 'Please analyze the attached document.';
  static const multipleAttachmentsPrompt =
      'Please analyze the attached documents.';

  /// Returns null when there is nothing to send: blank [text] and no [attachments].
  ///
  /// Text is sent as typed. With attachments, blank text is replaced by a default prompt and each
  /// attachment is appended as an [AttachmentEnvelope], the layout the daemon guardrail parses.
  ComposedMessage? call(String text, List<AttachedFile> attachments) {
    final isBlank = text.trim().isEmpty;
    if (isBlank && attachments.isEmpty) return null;
    if (attachments.isEmpty) {
      return ComposedMessage(content: text, agent: defaultAgent);
    }

    final prompt = !isBlank
        ? text
        : attachments.length == 1
        ? singleAttachmentPrompt
        : multipleAttachmentsPrompt;
    final buffer = StringBuffer(prompt);
    for (final attachment in attachments) {
      buffer
        ..write('\n\n')
        ..write(AttachmentEnvelope.encodeAttachedFile(attachment));
    }

    return ComposedMessage(
      content: buffer.toString(),
      agent: defaultAgent,
      ragAttachments: List.unmodifiable(
        attachments.where((attachment) => attachment.addToRag),
      ),
    );
  }
}
