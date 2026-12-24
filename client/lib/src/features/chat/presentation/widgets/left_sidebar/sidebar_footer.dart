// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:jun_client/src/core/theme/theme.dart';

import '../settings/settings_dialog.dart';

/// Renders the sidebar footer containing the user profile badge and global settings dialog trigger.
class SidebarFooter extends StatelessWidget {
  final bool isCollapsed;

  const SidebarFooter({super.key, required this.isCollapsed});

  @override
  Widget build(BuildContext context) {
    if (isCollapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Tooltip(
              message: 'Jun Dev\njun.dev@example.com',
              child: _buildAvatar(15),
            ),
            const SizedBox(height: 6),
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          _buildAvatar(17),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Jun Dev',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: JunTheme.textDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'jun.dev@example.com',
                  style: TextStyle(fontSize: 10, color: JunTheme.textMedium),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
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

  Widget _buildAvatar(double radius) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: JunTheme.primaryLight,
      child: Text(
        'JD',
        style: TextStyle(
          fontSize: radius * 0.75,
          fontWeight: FontWeight.bold,
          color: JunTheme.primary,
        ),
      ),
    );
  }
}
