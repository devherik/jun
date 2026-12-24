// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'system_prompt.dart';

/// Thrown when the stored prompts cannot be parsed. The unreadable store has been moved aside to
/// [backupPath] (so nothing is lost) and the next load starts from an empty store.
class PromptStoreCorruptedException implements Exception {
  final String backupPath;
  final Object cause;

  const PromptStoreCorruptedException(this.backupPath, this.cause);

  @override
  String toString() =>
      'Saved system prompts could not be read and were moved to $backupPath ($cause)';
}

/// Port / Repository contract for managing stored user system prompts.
///
/// [loadPrompts] (and the read-modify-write in [savePrompt]/[deletePrompt]) throws
/// [PromptStoreCorruptedException] rather than treating an unreadable store as empty.
abstract class PromptRepository {
  Future<List<SystemPrompt>> loadPrompts();
  Future<void> savePrompt(SystemPrompt prompt);
  Future<void> deletePrompt(String id);
}
