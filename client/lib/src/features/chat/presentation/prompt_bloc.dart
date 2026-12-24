// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/prompt_repository.dart';
import 'prompt_event.dart';
import 'prompt_state.dart';

/// BLoC managing user-defined System Prompts lifecycle.
class PromptBloc extends Bloc<PromptEvent, PromptState> {
  final PromptRepository promptRepository;

  PromptBloc({required this.promptRepository}) : super(const PromptState()) {
    on<LoadPrompts>(_onLoadPrompts);
    on<SavePrompt>(_onSavePrompt);
    on<DeletePrompt>(_onDeletePrompt);
  }

  Future<void> _onLoadPrompts(
    LoadPrompts event,
    Emitter<PromptState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: () => null));
    try {
      final list = await promptRepository.loadPrompts();
      emit(state.copyWith(isLoading: false, prompts: list));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: () => e.toString()));
    }
  }

  Future<void> _onSavePrompt(
    SavePrompt event,
    Emitter<PromptState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: () => null));
    try {
      await promptRepository.savePrompt(event.prompt);
      final list = await promptRepository.loadPrompts();
      emit(state.copyWith(isLoading: false, prompts: list));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: () => e.toString()));
    }
  }

  Future<void> _onDeletePrompt(
    DeletePrompt event,
    Emitter<PromptState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: () => null));
    try {
      await promptRepository.deletePrompt(event.id);
      final list = await promptRepository.loadPrompts();
      emit(state.copyWith(isLoading: false, prompts: list));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: () => e.toString()));
    }
  }
}
