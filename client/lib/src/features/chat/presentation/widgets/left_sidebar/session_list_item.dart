// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';

/// Renders an individual chat session item in either expanded card view or compact rail view.
class SessionListItem extends StatelessWidget {
  final ChatSession session;
  final bool isActive;
  final bool isCollapsed;

  const SessionListItem({
    super.key,
    required this.session,
    required this.isActive,
    required this.isCollapsed,
  });

  String _formatSessionSubtitle(DateTime? createdAt) {
    if (createdAt == null) return 'Thought stream';
    final now = DateTime.now();
    final diff = now.difference(createdAt);
    if (diff.inDays == 0) {
      final hour = createdAt.hour.toString().padLeft(2, '0');
      final minute = createdAt.minute.toString().padLeft(2, '0');
      return 'Today at $hour:$minute';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = session.title.trim().isEmpty
        ? 'Untitled Chat'
        : session.title;
    final subtitle = _formatSessionSubtitle(session.createdAt);

    if (isCollapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Center(
          child: Tooltip(
            message: title,
            preferBelow: false,
            child: InkWell(
              onTap: () {
                context.read<ChatBloc>().add(SelectSession(session.id));
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isActive ? JunTheme.primaryLight : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: isActive
                      ? Border.all(
                          color: JunTheme.primary.withValues(alpha: 0.3),
                        )
                      : null,
                ),
                child: Center(
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 18,
                    color: isActive ? JunTheme.primary : JunTheme.textMedium,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: () {
          context.read<ChatBloc>().add(SelectSession(session.id));
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? JunTheme.primaryLight : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isActive
                ? Border.all(color: JunTheme.primary.withValues(alpha: 0.3))
                : null,
          ),
          child: Row(
            children: [
              Icon(
                Icons.chat_bubble_outline_rounded,
                size: 16,
                color: isActive ? JunTheme.primary : JunTheme.textMedium,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isActive
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: isActive ? JunTheme.primary : JunTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: JunTheme.textLight,
                      ),
                    ),
                  ],
                ),
              ),
              if (isActive)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 15,
                    color: JunTheme.textMedium,
                  ),
                  tooltip: 'Delete session',
                  onPressed: () {
                    context.read<ChatBloc>().add(DeleteSession(session.id));
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
