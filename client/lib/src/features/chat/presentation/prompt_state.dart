// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

import '../domain/system_prompt.dart';

/// State representation for user-managed System Prompts.
class PromptState {
  final List<SystemPrompt> prompts;
  final bool isLoading;
  final String? error;

  const PromptState({
    this.prompts = const [],
    this.isLoading = false,
    this.error,
  });

  PromptState copyWith({
    List<SystemPrompt>? prompts,
    bool? isLoading,
    String? Function()? error,
  }) => PromptState(
    prompts: prompts ?? this.prompts,
    isLoading: isLoading ?? this.isLoading,
    error: error != null ? error() : this.error,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PromptState &&
          runtimeType == other.runtimeType &&
          listEquals(other.prompts, prompts) &&
          isLoading == other.isLoading &&
          error == other.error;

  @override
  int get hashCode => Object.hash(Object.hashAll(prompts), isLoading, error);
}
