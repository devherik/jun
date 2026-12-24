// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';

/// Tab for managing standard agent tools, filesystem sandbox, and terminal execution HITL security.
class ToolsSandboxTab extends StatefulWidget {
  final ConfigState state;

  const ToolsSandboxTab({super.key, required this.state});

  @override
  State<ToolsSandboxTab> createState() => _ToolsSandboxTabState();
}

class _ToolsSandboxTabState extends State<ToolsSandboxTab> {
  final TextEditingController _newSafeCommandController =
      TextEditingController();
  final TextEditingController _pathController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _syncControllers(widget.state.securitySettings);
    context.read<ConfigBloc>().add(const LoadSecuritySettings());
  }

  @override
  void didUpdateWidget(covariant ToolsSandboxTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.securitySettings != oldWidget.state.securitySettings) {
      _syncControllers(widget.state.securitySettings);
    }
  }

  void _syncControllers(SecuritySettings? settings) {
    if (settings != null && _pathController.text != settings.sandboxPath) {
      _pathController.text = settings.sandboxPath;
    }
  }

  @override
  void dispose() {
    _newSafeCommandController.dispose();
    _pathController.dispose();
    super.dispose();
  }

  Future<void> _pickDirectory(SecuritySettings current) async {
    try {
      final selectedUri = await FilePicker.pickDirectory();
      // The picker can stay open for a long time; the tab may be gone when it returns.
      if (!mounted) return;
      final selectedDirectory = selectedUri?.toFilePath();
      if (selectedDirectory != null && selectedDirectory.isNotEmpty) {
        setState(() {
          _pathController.text = selectedDirectory;
        });
        final updated = current.copyWith(sandboxPath: selectedDirectory);
        if (mounted) {
          context.read<ConfigBloc>().add(UpdateSecuritySettingsEvent(updated));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to select directory: $e')),
        );
      }
    }
  }

  void _updateSettings(SecuritySettings Function(SecuritySettings) updater) {
    final current =
        widget.state.securitySettings ??
        const SecuritySettings(
          sandboxMode: 'SANDBOXED',
          sandboxPath: '',
          allowFileTools: true,
          allowTerminalTool: true,
          requireTerminalHitl: true,
        );
    final updated = updater(current);
    context.read<ConfigBloc>().add(UpdateSecuritySettingsEvent(updated));
  }

  void _addSafeCommand() {
    final text = _newSafeCommandController.text.trim();
    if (text.isEmpty) return;
    context.read<ConfigBloc>().add(AddSafeCommandEvent(text));
    _newSafeCommandController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final settings =
        widget.state.securitySettings ??
        SecuritySettings(
          sandboxMode: 'SANDBOXED',
          sandboxPath: '',
          allowFileTools: true,
          allowTerminalTool: true,
          requireTerminalHitl: true,
        );

    final isSandboxed = settings.sandboxMode.toUpperCase() == 'SANDBOXED';
    final safeCommands = widget.state.safeCommands;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Section Header
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: JunTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.security_outlined,
                color: JunTheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Standard Tools & Sandbox',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: JunTheme.textDark,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Filesystem boundaries & command safeguards',
                    style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 1. Filesystem Sandbox Card
        _buildSectionCard(
          title: 'Filesystem Sandbox',
          icon: Icons.folder_special_outlined,
          children: [
            const Text(
              'Determine where agents are allowed to inspect and manipulate files.',
              style: TextStyle(fontSize: 12, color: JunTheme.textMedium),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment<String>(
                  value: 'SANDBOXED',
                  label: Text('Sandboxed', style: TextStyle(fontSize: 12)),
                  icon: Icon(Icons.lock_outline, size: 16),
                ),
                ButtonSegment<String>(
                  value: 'FREE',
                  label: Text(
                    'Free (Unrestricted)',
                    style: TextStyle(fontSize: 12),
                  ),
                  icon: Icon(Icons.lock_open_outlined, size: 16),
                ),
              ],
              selected: {isSandboxed ? 'SANDBOXED' : 'FREE'},
              onSelectionChanged: (newSelection) {
                final mode = newSelection.first;
                _updateSettings((s) => s.copyWith(sandboxMode: mode));
              },
              style: ButtonStyle(
                visualDensity: VisualDensity.compact,
                textStyle: WidgetStateProperty.all(
                  const TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (isSandboxed) ...[
              const Text(
                'Sandbox Directory Path',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: JunTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pathController,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: '/path/to/workspace',
                        hintStyle: const TextStyle(fontSize: 12),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: JunTheme.border),
                        ),
                      ),
                      onSubmitted: (val) {
                        _updateSettings(
                          (s) => s.copyWith(sandboxPath: val.trim()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _pickDirectory(settings),
                    icon: const Icon(Icons.folder_open, size: 14),
                    label: const Text('Browse', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 14,
                      color: Colors.blue.shade800,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        settings.sandboxPath.isEmpty
                            ? 'Warning: When path is empty, working directory is used.'
                            : 'Agents are confined to this directory and its subfolders.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: Colors.amber.shade900,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Unrestricted Mode: Agents can access and modify any file your OS user account has permission to read or write.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.amber.shade900,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),

        // 2. Built-in Tools Matrix
        _buildSectionCard(
          title: 'Standard Built-in Tools',
          icon: Icons.handyman_outlined,
          children: [
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'Local File Operations',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Provides read_file, write_file, list_directory',
                style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
              ),
              value: settings.allowFileTools,
              activeTrackColor: JunTheme.primary,
              onChanged: (val) {
                _updateSettings((s) => s.copyWith(allowFileTools: val));
              },
            ),
            const Divider(height: 16),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'Terminal Command Execution',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Provides run_terminal_command',
                style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
              ),
              value: settings.allowTerminalTool,
              activeTrackColor: JunTheme.primary,
              onChanged: (val) {
                _updateSettings((s) => s.copyWith(allowTerminalTool: val));
              },
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 3. Terminal Execution & HITL
        if (settings.allowTerminalTool)
          _buildSectionCard(
            title: 'Terminal Security & HITL',
            icon: Icons.shield_outlined,
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text(
                  'Require Approval for Commands',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Prompts user confirmation before executing terminal tools',
                  style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                ),
                value: settings.requireTerminalHitl,
                activeTrackColor: JunTheme.primary,
                onChanged: (val) {
                  _updateSettings((s) => s.copyWith(requireTerminalHitl: val));
                },
              ),
              if (!settings.requireTerminalHitl) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.gpp_maybe_outlined,
                        size: 16,
                        color: Colors.red.shade800,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Dangerous: Commands will run automatically without prompting for confirmation.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.red.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'Safe Commands (Allowlist)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: JunTheme.textDark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Prefix patterns that bypass HITL confirmation (e.g. "git status", "ls", "npm test").',
                style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newSafeCommandController,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'e.g. git status',
                        hintStyle: const TextStyle(fontSize: 12),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: JunTheme.border),
                        ),
                      ),
                      onSubmitted: (_) => _addSafeCommand(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _addSafeCommand,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: JunTheme.primary,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      elevation: 0,
                    ),
                    child: const Text('Add', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (safeCommands.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  alignment: Alignment.center,
                  child: const Text(
                    'No safe commands registered yet.',
                    style: TextStyle(
                      fontSize: 11,
                      color: JunTheme.textMedium,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                )
              else
                Material(
                  color: JunTheme.bgCanvas,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: JunTheme.border),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: safeCommands.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = safeCommands[index];
                        return ListTile(
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                          ),
                          leading: const Icon(
                            Icons.verified_outlined,
                            size: 16,
                            color: Colors.green,
                          ),
                          title: Text(
                            item.pattern,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: JunTheme.textDark,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 16),
                            color: Colors.red.shade400,
                            tooltip: 'Delete pattern',
                            onPressed: () {
                              context.read<ConfigBloc>().add(
                                DeleteSafeCommandEvent(item.id),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: JunTheme.border),
          boxShadow: JunTheme.softShadow,
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: JunTheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: JunTheme.textDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}
