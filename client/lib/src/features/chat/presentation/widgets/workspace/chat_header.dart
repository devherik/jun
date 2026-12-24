// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';

import '../settings/settings_dialog.dart';
import 'dialogs/rename_session_dialog.dart';

/// Renders the top workspace header bar with session title, model selector, telemetry badge, and settings shortcut.
class ChatHeader extends StatelessWidget {
  final ChatSession activeSession;
  final int totalTokens;
  final int totalLLMDurationMs;

  const ChatHeader({
    super.key,
    required this.activeSession,
    required this.totalTokens,
    required this.totalLLMDurationMs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      color: Colors.white,
      child: Row(
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            color: JunTheme.primary.withValues(alpha: 0.8),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              activeSession.title.isEmpty
                  ? 'Untitled Chat'
                  : activeSession.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: JunTheme.textDark,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 16),
            tooltip: 'Rename session',
            onPressed: () => showRenameSessionDialog(context, activeSession),
            color: JunTheme.textMedium,
          ),
          const SizedBox(width: 8),
          // Dynamic Active Model Selector
          BlocBuilder<ConfigBloc, ConfigState>(
            builder: (context, configState) {
              final activeModels = configState.activeModels;
              final selected = configState.selectedModel;

              if (activeModels.isEmpty) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: JunTheme.bgCanvas,
                    border: Border.all(color: JunTheme.border),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox(width: 6, height: 6),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'No active models',
                        style: TextStyle(
                          fontSize: 12,
                          color: JunTheme.textMedium,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }

              final currentVal =
                  activeModels.any((m) => m.modelName == selected)
                  ? selected
                  : activeModels.first.modelName;

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: JunTheme.bgCanvas,
                  border: Border.all(color: JunTheme.border),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: currentVal,
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      size: 14,
                      color: JunTheme.textMedium,
                    ),
                    isDense: true,
                    style: const TextStyle(
                      fontSize: 12,
                      color: JunTheme.textDark,
                      fontWeight: FontWeight.w500,
                    ),
                    items: activeModels.map((m) {
                      return DropdownMenuItem<String>(
                        value: m.modelName,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              m.displayName.isNotEmpty
                                  ? m.displayName
                                  : m.modelName,
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (newModel) {
                      if (newModel != null) {
                        context.read<ConfigBloc>().add(
                          SelectModelEvent(newModel),
                        );
                      }
                    },
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          // Live Session Telemetry Chip
          InkWell(
            onTap: () => showSettingsDialog(context, initialTab: 3),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: JunTheme.bgCanvas,
                border: Border.all(color: JunTheme.border),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(Icons.bolt, size: 14, color: JunTheme.primary),
                  const SizedBox(width: 4),
                  Text(
                    '$totalTokens tok · ${totalLLMDurationMs}ms',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: JunTheme.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Secondary Thoughts & Transparency Toggle Button
          BlocBuilder<ChatBloc, ChatState>(
            builder: (context, chatState) {
              final isVisible = chatState.showSecondaryThoughts;
              return IconButton(
                icon: Icon(
                  isVisible
                      ? Icons.psychology_rounded
                      : Icons.psychology_outlined,
                  size: 18,
                  color: isVisible ? JunTheme.primary : JunTheme.textLight,
                ),
                tooltip: isVisible
                    ? 'Secondary thoughts: Visible (Click to hide)'
                    : 'Secondary thoughts: Hidden (Click to show)',
                onPressed: () {
                  context.read<ChatBloc>().add(
                    const ToggleSecondaryThoughtsVisibility(),
                  );
                },
              );
            },
          ),
          const SizedBox(width: 4),
          // Settings Dialog Shortcut
          IconButton(
            icon: const Icon(Icons.settings_outlined, size: 18),
            tooltip: 'Settings (⌘ ,)',
            onPressed: () => showSettingsDialog(context),
            color: JunTheme.textMedium,
          ),
        ],
      ),
    );
  }
}
