// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../chat_bloc.dart';
import '../chat_state.dart';
import 'left_sidebar/new_conversation_button.dart';
import 'left_sidebar/session_list_view.dart';
import 'left_sidebar/sidecar_status_banner.dart';
import 'left_sidebar/sidebar_footer.dart';
import 'left_sidebar/sidebar_header.dart';

/// Renders the Left Sidebar for conversation history, search, sidecar health, and user profile.
///
/// Supports an animated collapsible transition between expanded mode (280px) and compact rail mode (68px).
class LeftSidebar extends StatelessWidget {
  const LeftSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatBloc, ChatState>(
      buildWhen: (prev, curr) =>
          prev.isSidebarCollapsed != curr.isSidebarCollapsed,
      builder: (context, state) {
        final isCollapsed = state.isSidebarCollapsed;
        final targetWidth = isCollapsed ? 68.0 : 280.0;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          width: targetWidth,
          clipBehavior: Clip.hardEdge,
          color: Colors.white,
          child: OverflowBox(
            minWidth: targetWidth,
            maxWidth: targetWidth,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: targetWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Header (Logo, title, shortcut badge, and collapse/expand button)
                  SidebarHeader(isCollapsed: isCollapsed),

                  // 2. New Conversation Trigger Button
                  NewConversationButton(isCollapsed: isCollapsed),

                  const SizedBox(height: 8),

                  // 3. Conversations List
                  Expanded(child: SessionListView(isCollapsed: isCollapsed)),

                  // 4. Sidecar Daemon Health Status Banner
                  SidecarStatusBanner(isCollapsed: isCollapsed),

                  const Divider(height: 1),

                  // 5. User Profile Footer & Settings Trigger
                  SidebarFooter(isCollapsed: isCollapsed),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
