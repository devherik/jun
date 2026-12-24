// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';

/// Renders the sidebar header displaying brand identity, shortcuts, and the collapse/expand toggle.
class SidebarHeader extends StatelessWidget {
  final bool isCollapsed;

  const SidebarHeader({super.key, required this.isCollapsed});

  @override
  Widget build(BuildContext context) {
    if (isCollapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            _buildLogo(),
            const SizedBox(height: 8),
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded, size: 20),
              tooltip: 'Expand sidebar (⌘ B)',
              color: JunTheme.textMedium,
              onPressed: () {
                context.read<ChatBloc>().add(const ToggleSidebarCollapse());
              },
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 12, 12),
      child: Row(
        children: [
          _buildLogo(),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Jun Harness',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: JunTheme.textDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'LLM Orchestration',
                  style: TextStyle(fontSize: 10, color: JunTheme.textMedium),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: JunTheme.bgCanvas,
              border: Border.all(color: JunTheme.border),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              '⌘ K',
              style: TextStyle(fontSize: 10, color: JunTheme.textMedium),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, size: 20),
            tooltip: 'Collapse sidebar (⌘ B)',
            color: JunTheme.textMedium,
            onPressed: () {
              context.read<ChatBloc>().add(const ToggleSidebarCollapse());
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: JunTheme.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Center(
        child: Text(
          'J',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
    );
  }
}
