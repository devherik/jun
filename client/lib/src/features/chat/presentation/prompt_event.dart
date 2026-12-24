// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import '../domain/system_prompt.dart';

/// Sealed class defining events dispatched to [PromptBloc].
sealed class PromptEvent {
  const PromptEvent();
}

/// Dispatched to load all user system prompts from repository.
class LoadPrompts extends PromptEvent {
  const LoadPrompts();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoadPrompts && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Dispatched to create or update a user system prompt.
class SavePrompt extends PromptEvent {
  final SystemPrompt prompt;
  const SavePrompt(this.prompt);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SavePrompt &&
          runtimeType == other.runtimeType &&
          prompt == other.prompt;

  @override
  int get hashCode => prompt.hashCode;
}

/// Dispatched to delete a user system prompt.
class DeletePrompt extends PromptEvent {
  final String id;
  const DeletePrompt(this.id);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeletePrompt &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
