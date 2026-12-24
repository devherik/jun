// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/prompt_event.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/settings/config_tab.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/settings/mcp_server_tab.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/settings/rag_docs_tab.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/settings/tools_sandbox_tab.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/settings/system_prompts_tab.dart';

import 'telemetry_view.dart';

/// Opens the centralized Settings & Telemetry modal.
Future<void> showSettingsDialog(
  BuildContext context, {
  int initialTab = 0,
}) async {
  context.read<ConfigBloc>().add(const LoadConfigs());
  context.read<ConfigBloc>().add(const LoadSecuritySettings());
  context.read<PromptBloc>().add(const LoadPrompts());
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => SettingsDialog(initialTab: initialTab),
  );
}

/// Comprehensive Settings Modal housing LLM, MCP, RAG, Telemetry, and App configurations.
class SettingsDialog extends StatefulWidget {
  final int initialTab;

  const SettingsDialog({super.key, this.initialTab = 0});

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late int _selectedTab;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: JunTheme.border),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 900,
          maxHeight: 650,
          minWidth: 700,
          minHeight: 500,
        ),
        child: Column(
          children: [
            // Modal Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
              child: Row(
                children: [
                  const Icon(
                    Icons.settings_suggest_outlined,
                    size: 20,
                    color: JunTheme.primary,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Settings & Orchestration',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: JunTheme.textDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: JunTheme.bgCanvas,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: JunTheme.border),
                    ),
                    child: const Text(
                      '⌘ , / Ctrl ,',
                      style: TextStyle(
                        fontSize: 10,
                        color: JunTheme.textMedium,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close (Esc)',
                    color: JunTheme.textMedium,
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Modal Body: Left Navigation Sidebar + Right Content Area
            Expanded(
              child: Row(
                children: [
                  // Left Nav Sidebar
                  Container(
                    width: 210,
                    color: JunTheme.bgCanvas,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      children: [
                        _buildNavItem(
                          0,
                          'LLM & Models',
                          Icons.smart_toy_outlined,
                        ),
                        _buildNavItem(
                          1,
                          'System Prompts',
                          Icons.psychology_outlined,
                        ),
                        _buildNavItem(2, 'MCP Servers', Icons.hub_outlined),
                        _buildNavItem(
                          3,
                          'Tools & Sandbox',
                          Icons.security_outlined,
                        ),
                        _buildNavItem(
                          4,
                          'RAG Knowledge',
                          Icons.folder_copy_outlined,
                        ),
                        _buildNavItem(
                          5,
                          'Telemetry & Tokens',
                          Icons.query_stats_outlined,
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 12,
                          ),
                          child: Divider(),
                        ),
                        _buildNavItem(6, 'Preferences', Icons.tune_outlined),
                      ],
                    ),
                  ),

                  const VerticalDivider(width: 1),

                  // Right Content Area
                  Expanded(
                    child: BlocBuilder<ConfigBloc, ConfigState>(
                      builder: (context, configState) {
                        return BlocBuilder<ChatBloc, ChatState>(
                          builder: (context, chatState) {
                            return _buildTabContent(configState, chatState);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, String label, IconData icon) {
    final isSelected = _selectedTab == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: () => setState(() => _selectedTab = index),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? JunTheme.primaryLight : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isSelected
                ? Border.all(color: JunTheme.primary.withValues(alpha: 0.3))
                : null,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? JunTheme.primary : JunTheme.textMedium,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                    color: isSelected ? JunTheme.primary : JunTheme.textDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(ConfigState configState, ChatState chatState) {
    switch (_selectedTab) {
      case 0:
        return ConfigTab(state: configState);
      case 1:
        return const SystemPromptsTab();
      case 2:
        return McpServerTab(state: configState);
      case 3:
        return ToolsSandboxTab(state: configState);
      case 4:
        return RagDocsTab(state: configState);
      case 5:
        return TelemetryView(chatState: chatState);
      case 6:
        return _buildPreferencesTab();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPreferencesTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Desktop Preferences',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: JunTheme.textDark,
          ),
        ),
        const SizedBox(height: 16),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Sidecar Startup Daemon',
            style: TextStyle(fontSize: 13, color: JunTheme.textDark),
          ),
          subtitle: const Text(
            'Automatically bootstrap native jun-daemon on startup',
            style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
          ),
          trailing: Switch.adaptive(
            value: true,
            onChanged: (val) {},
            activeThumbColor: JunTheme.primary,
          ),
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Development Logging Mode',
            style: TextStyle(fontSize: 13, color: JunTheme.textDark),
          ),
          subtitle: const Text(
            'Pipes verbose slog debug logs to console output',
            style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
          ),
          trailing: Switch.adaptive(
            value: true,
            onChanged: (val) {},
            activeThumbColor: JunTheme.primary,
          ),
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Theme Preference',
            style: TextStyle(fontSize: 13, color: JunTheme.textDark),
          ),
          subtitle: const Text(
            'Sync UI theme mode with OS system preferences',
            style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
          ),
          trailing: Switch.adaptive(
            value: false,
            onChanged: (val) {},
            activeThumbColor: JunTheme.primary,
          ),
        ),
      ],
    );
  }
}
