// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

/// Domain entity representing a user-defined System Prompt template.
class SystemPrompt {
  final String id;
  final String title;
  final String content;
  final DateTime createdAt;

  const SystemPrompt({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'content': content,
    'created_at': createdAt.toIso8601String(),
  };

  factory SystemPrompt.fromJson(Map<String, dynamic> json) => SystemPrompt(
    id: json['id'] as String,
    title: json['title'] as String,
    content: json['content'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  SystemPrompt copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdAt,
  }) => SystemPrompt(
    id: id ?? this.id,
    title: title ?? this.title,
    content: content ?? this.content,
    createdAt: createdAt ?? this.createdAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemPrompt &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          content == other.content &&
          createdAt == other.createdAt;

  @override
  int get hashCode =>
      id.hashCode ^ title.hashCode ^ content.hashCode ^ createdAt.hashCode;
}
