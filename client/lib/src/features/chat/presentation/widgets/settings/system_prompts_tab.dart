// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/domain/system_prompt.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_event.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_state.dart';
import 'package:jun_client/src/core/widgets/dialog_controllers.dart';

/// Tab in Settings Dialog for managing user-defined System Prompts.
class SystemPromptsTab extends StatelessWidget {
  const SystemPromptsTab({super.key});

  void _showPromptDialog(BuildContext context, [SystemPrompt? promptToEdit]) {
    final isEditing = promptToEdit != null;

    showDialog(
      context: context,
      builder: (_) => DialogControllers(
        initialTexts: [promptToEdit?.title ?? '', promptToEdit?.content ?? ''],
        builder: (ctx, controllers) {
          final titleController = controllers[0];
          final contentController = controllers[1];

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: JunTheme.border),
            ),
            title: Text(
              isEditing ? 'Edit System Prompt' : 'New System Prompt',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 460, maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: titleController,
                    autofocus: !isEditing,
                    decoration: const InputDecoration(
                      labelText: 'Prompt Title',
                      hintText: 'e.g. Code Reviewer, System Architect',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: contentController,
                    minLines: 5,
                    maxLines: 10,
                    decoration: const InputDecoration(
                      labelText: 'System Instructions',
                      hintText: 'Enter instructions for the agent...',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: JunTheme.textMedium),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  final title = titleController.text.trim();
                  final content = contentController.text.trim();
                  if (title.isEmpty || content.isEmpty) {
                    return;
                  }
                  final prompt = SystemPrompt(
                    id:
                        promptToEdit?.id ??
                        'prompt_${DateTime.now().millisecondsSinceEpoch}',
                    title: title,
                    content: content,
                    createdAt: promptToEdit?.createdAt ?? DateTime.now(),
                  );
                  context.read<PromptBloc>().add(SavePrompt(prompt));
                  Navigator.of(ctx).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: JunTheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: Text(isEditing ? 'Update' : 'Create'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeletePrompt(BuildContext context, SystemPrompt prompt) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Prompt'),
        content: Text('Are you sure you want to delete "${prompt.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<PromptBloc>().add(DeletePrompt(prompt.id));
              Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PromptBloc, PromptState>(
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'System Prompts',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: JunTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Configure custom system prompts for your chat sessions',
                          style: TextStyle(
                            fontSize: 12,
                            color: JunTheme.textMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: () => _showPromptDialog(context),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('New Prompt'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: JunTheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Content Area
              Expanded(
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : state.prompts.isEmpty
                    ? _buildEmptyState(context)
                    : _buildPromptList(context, state.prompts),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.psychology_outlined,
            size: 48,
            color: JunTheme.textMedium.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No System Prompts Defined',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: JunTheme.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Create your first custom system prompt to guide agent behaviors.',
            style: TextStyle(fontSize: 12, color: JunTheme.textMedium),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _showPromptDialog(context),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Create Prompt'),
            style: OutlinedButton.styleFrom(
              foregroundColor: JunTheme.primary,
              side: const BorderSide(color: JunTheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromptList(BuildContext context, List<SystemPrompt> prompts) {
    return ListView.separated(
      itemCount: prompts.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final prompt = prompts[index];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: JunTheme.border),
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.terminal_outlined,
                    size: 16,
                    color: JunTheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      prompt.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: JunTheme.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    color: JunTheme.textMedium,
                    tooltip: 'Edit Prompt',
                    onPressed: () => _showPromptDialog(context, prompt),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 16),
                    color: Colors.red,
                    tooltip: 'Delete Prompt',
                    onPressed: () => _confirmDeletePrompt(context, prompt),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: JunTheme.bgCanvas,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: JunTheme.border.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  prompt.content,
                  style: TextStyle(
                    fontSize: 12,
                    color: JunTheme.textDark,
                    fontFamily: 'monospace',
                    height: 1.4,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
