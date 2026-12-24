// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';

import 'session_list_item.dart';

/// Renders the scrollable list of chat sessions with loading and empty state representations.
class SessionListView extends StatelessWidget {
  final bool isCollapsed;

  const SessionListView({super.key, required this.isCollapsed});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatBloc, ChatState>(
      builder: (context, state) {
        if (state.isLoading && state.sessions.isEmpty) {
          return const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }

        if (state.sessions.isEmpty) {
          if (isCollapsed) {
            return const Center(
              child: Tooltip(
                message: 'No conversations yet',
                child: Icon(
                  Icons.forum_outlined,
                  size: 20,
                  color: JunTheme.textLight,
                ),
              ),
            );
          }
          return const Center(
            child: Text(
              'No conversations yet',
              style: TextStyle(color: JunTheme.textLight, fontSize: 13),
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 4 : 12),
          itemCount: state.sessions.length,
          itemBuilder: (context, index) {
            final session = state.sessions[index];
            final isActive = state.activeSession?.id == session.id;

            return SessionListItem(
              session: session,
              isActive: isActive,
              isCollapsed: isCollapsed,
            );
          },
        );
      },
    );
  }
}
