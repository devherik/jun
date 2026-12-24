// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/domain/system_prompt.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_event.dart';
import 'package:jun_client/src/core/widgets/dialog_controllers.dart';

/// Shows the dialog to create a new chat session with an optional system prompt override.
Future<void> showNewConversationDialog(BuildContext context) async {
  final chatBloc = context.read<ChatBloc>();
  PromptBloc? promptBloc;
  try {
    promptBloc = context.read<PromptBloc>()..add(const LoadPrompts());
  } catch (_) {}
  SystemPrompt? selectedPrompt;

  return showDialog<void>(
    context: context,
    builder: (_) => DialogControllers(
      initialTexts: ['New Conversation'],
      builder: (ctx, controllers) {
        final controller = controllers[0];

        final dialogContent = StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final availablePrompts = promptBloc != null
                ? dialogCtx.watch<PromptBloc>().state.prompts
                : const <SystemPrompt>[];

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: JunTheme.border),
              ),
              title: const Text(
                'New Conversation',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 420, maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: controller,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Session Title',
                        hintText: 'Enter session title...',
                        border: OutlineInputBorder(),
                      ),
                      style: const TextStyle(fontSize: 13),
                      onSubmitted: (value) {
                        final title = value.trim();
                        if (title.isNotEmpty) {
                          chatBloc.add(
                            CreateSession(
                              title: title,
                              systemPromptOverride:
                                  selectedPrompt?.content ?? '',
                            ),
                          );
                        }
                        Navigator.pop(ctx);
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<SystemPrompt?>(
                      initialValue: selectedPrompt,
                      decoration: const InputDecoration(
                        labelText: 'System Prompt',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem<SystemPrompt?>(
                          value: null,
                          child: Text(
                            'None (Default Assistant)',
                            style: TextStyle(
                              fontSize: 13,
                              color: JunTheme.textDark,
                            ),
                          ),
                        ),
                        ...availablePrompts.map(
                          (p) => DropdownMenuItem<SystemPrompt?>(
                            value: p,
                            child: Text(
                              p.title,
                              style: const TextStyle(
                                fontSize: 13,
                                color: JunTheme.textDark,
                              ),
                            ),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        setDialogState(() {
                          selectedPrompt = val;
                        });
                      },
                    ),
                    if (availablePrompts.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 6, left: 4),
                        child: Text(
                          'No custom prompts defined. You can create them in Settings.',
                          style: TextStyle(
                            fontSize: 11,
                            color: JunTheme.textMedium,
                          ),
                        ),
                      ),
                    if (selectedPrompt != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: JunTheme.bgCanvas,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: JunTheme.border.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Text(
                          selectedPrompt!.content,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: JunTheme.textMedium,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: JunTheme.textMedium),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final title = controller.text.trim();
                    if (title.isNotEmpty) {
                      chatBloc.add(
                        CreateSession(
                          title: title,
                          systemPromptOverride: selectedPrompt?.content ?? '',
                        ),
                      );
                    }
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: JunTheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );

        if (promptBloc != null) {
          return BlocProvider<PromptBloc>.value(
            value: promptBloc,
            child: dialogContent,
          );
        }
        return dialogContent;
      },
    ),
  );
}
