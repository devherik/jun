// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

/// Canonical sender role for a chat message.
enum MessageSender {
  user('USER'),
  agent('AGENT'),
  system('SYSTEM'),
  tool('TOOL');

  final String value;
  const MessageSender(this.value);

  static MessageSender fromString(String raw) {
    switch (raw.toUpperCase()) {
      case 'USER':
        return MessageSender.user;
      case 'AGENT':
        return MessageSender.agent;
      case 'SYSTEM':
        return MessageSender.system;
      case 'TOOL':
        return MessageSender.tool;
      default:
        return MessageSender.user;
    }
  }
}

/// Pure domain entity representing a chat session.
@immutable
class ChatSession {
  final String id;
  final String title;
  final DateTime? createdAt;
  final String systemPromptOverride;

  const ChatSession({
    this.id = '',
    this.title = '',
    this.createdAt,
    this.systemPromptOverride = '',
  });

  ChatSession copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    String? systemPromptOverride,
  }) {
    return ChatSession(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      systemPromptOverride: systemPromptOverride ?? this.systemPromptOverride,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatSession &&
        other.id == id &&
        other.title == title &&
        other.createdAt == createdAt &&
        other.systemPromptOverride == systemPromptOverride;
  }

  @override
  int get hashCode => Object.hash(id, title, createdAt, systemPromptOverride);
}

/// Pure domain entity representing an immutable chat message.
@immutable
class Message {
  final String id;
  final String sessionId;
  final String sender;
  final String content;
  final DateTime? createdAt;

  const Message({
    this.id = '',
    this.sessionId = '',
    this.sender = '',
    this.content = '',
    this.createdAt,
  });

  MessageSender get senderRole => MessageSender.fromString(sender);

  Message copyWith({
    String? id,
    String? sessionId,
    String? sender,
    String? content,
    DateTime? createdAt,
  }) {
    return Message(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      sender: sender ?? this.sender,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Message &&
        other.id == id &&
        other.sessionId == sessionId &&
        other.sender == sender &&
        other.content == content &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(id, sessionId, sender, content, createdAt);
}
