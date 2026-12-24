// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';

import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';

class McpServerTab extends StatefulWidget {
  final ConfigState state;
  const McpServerTab({super.key, required this.state});

  @override
  State<McpServerTab> createState() => _McpServerTabState();
}

class _McpServerTabState extends State<McpServerTab> {
  final Set<String> _expandedServers = {};

  void _toggleServerExpanded(String serverName) {
    setState(() {
      if (_expandedServers.contains(serverName)) {
        _expandedServers.remove(serverName);
      } else {
        _expandedServers.add(serverName);
      }
    });
  }

  void _showAddMcpServerDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => const _AddMcpServerDialog());
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Text(
              'Model Context Protocol (MCP)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: JunTheme.textDark,
              ),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.refresh, size: 14),
              tooltip: 'Refresh Servers & Tools',
              onPressed: () {
                context.read<ConfigBloc>().add(const LoadConfigs());
              },
              style: IconButton.styleFrom(
                foregroundColor: JunTheme.textMedium,
                padding: const EdgeInsets.all(4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () => _showAddMcpServerDialog(context),
              icon: const Icon(Icons.add, size: 14),
              label: const Text('Add Server', style: TextStyle(fontSize: 11)),
              style: TextButton.styleFrom(
                foregroundColor: JunTheme.primary,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (widget.state.mcpServers.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            decoration: BoxDecoration(
              border: Border.all(color: JunTheme.border),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.extension_off_outlined,
                  size: 32,
                  color: JunTheme.textLight,
                ),
                const SizedBox(height: 8),
                const Text(
                  'No MCP servers registered.',
                  style: TextStyle(fontSize: 12, color: JunTheme.textLight),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _showAddMcpServerDialog(context),
                  icon: const Icon(Icons.add, size: 14),
                  label: const Text(
                    'Add First Server',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          )
        else
          ...widget.state.mcpServers.map((server) {
            final name = server.name;
            final isStdio = server.transport == 'STDIO';
            final isExpanded = _expandedServers.contains(name);
            final toolCount = server.tools.length;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: server.isActive
                        ? (server.isRunning
                              ? JunTheme.primary.withValues(alpha: 0.3)
                              : JunTheme.border)
                        : JunTheme.border,
                  ),
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.white,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: server.isActive
                                  ? (server.isRunning
                                        ? JunTheme.primary.withValues(
                                            alpha: 0.1,
                                          )
                                        : JunTheme.bgCanvas)
                                  : JunTheme.bgCanvas,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              isStdio ? Icons.terminal : Icons.cloud_outlined,
                              color: server.isActive
                                  ? (server.isRunning
                                        ? JunTheme.primary
                                        : JunTheme.textMedium)
                                  : JunTheme.textLight,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        name,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: JunTheme.textDark,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    // Status Badge (Online / Offline / Disabled)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: !server.isActive
                                            ? Colors.grey.shade100
                                            : server.isRunning
                                            ? Colors.green.shade50
                                            : Colors.amber.shade50,
                                        border: Border.all(
                                          color: !server.isActive
                                              ? Colors.grey.shade300
                                              : server.isRunning
                                              ? Colors.green.shade200
                                              : Colors.amber.shade200,
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 5,
                                            height: 5,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: !server.isActive
                                                  ? Colors.grey.shade400
                                                  : server.isRunning
                                                  ? Colors.green.shade600
                                                  : Colors.amber.shade600,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            !server.isActive
                                                ? 'Disabled'
                                                : server.isRunning
                                                ? 'Online'
                                                : 'Offline',
                                            style: TextStyle(
                                              fontSize: 8,
                                              fontWeight: FontWeight.bold,
                                              color: !server.isActive
                                                  ? Colors.grey.shade600
                                                  : server.isRunning
                                                  ? Colors.green.shade900
                                                  : Colors.amber.shade900,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    // Transport Badge
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: JunTheme.bgCanvas,
                                        border: Border.all(
                                          color: JunTheme.border,
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        server.transport,
                                        style: const TextStyle(
                                          fontSize: 8,
                                          color: JunTheme.textMedium,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    // Trust Badge
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: server.trustStatus == 'TRUSTED'
                                            ? Colors.blue.shade50
                                            : server.trustStatus == 'BLOCKED'
                                            ? Colors.red.shade50
                                            : Colors.amber.shade50,
                                        border: Border.all(
                                          color: server.trustStatus == 'TRUSTED'
                                              ? Colors.blue.shade200
                                              : server.trustStatus == 'BLOCKED'
                                              ? Colors.red.shade200
                                              : Colors.amber.shade200,
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        server.trustStatus == 'TRUSTED'
                                            ? 'Trusted'
                                            : server.trustStatus == 'BLOCKED'
                                            ? 'Blocked'
                                            : 'Pending Audit',
                                        style: TextStyle(
                                          fontSize: 8,
                                          color: server.trustStatus == 'TRUSTED'
                                              ? Colors.blue.shade900
                                              : server.trustStatus == 'BLOCKED'
                                              ? Colors.red.shade900
                                              : Colors.amber.shade900,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isStdio
                                      ? '${server.executionPath} ${server.args.join(" ")}'
                                            .trim()
                                      : server.executionPath,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontFamily: 'monospace',
                                    color: JunTheme.textLight,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.verified_user_outlined,
                              size: 16,
                              color: JunTheme.textMedium,
                            ),
                            tooltip: 'Change Trust Status',
                            onSelected: (val) {
                              context.read<ConfigBloc>().add(
                                TrustMCPServerEvent(
                                  name: name,
                                  trustStatus: val,
                                ),
                              );
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'TRUSTED',
                                child: Text('Trust Server'),
                              ),
                              const PopupMenuItem(
                                value: 'BLOCKED',
                                child: Text('Block Server'),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 16,
                              color: Colors.red,
                            ),
                            onPressed: () {
                              context.read<ConfigBloc>().add(
                                DeleteMCPServer(name),
                              );
                            },
                          ),
                          Switch.adaptive(
                            value: server.isActive,
                            onChanged: (val) {
                              final updated = MCPServer(
                                name: server.name,
                                transport: server.transport,
                                executionPath: server.executionPath,
                                args: server.args,
                                isActive: val,
                              );
                              context.read<ConfigBloc>().add(
                                ToggleMCPServer(updated),
                              );
                            },
                            activeThumbColor: JunTheme.primary,
                          ),
                        ],
                      ),
                    ),
                    // Expandable Tools Section
                    InkWell(
                      onTap: () => _toggleServerExpanded(name),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: JunTheme.bgCanvas,
                          border: const Border(
                            top: BorderSide(color: JunTheme.border),
                          ),
                          borderRadius: isExpanded
                              ? BorderRadius.zero
                              : const BorderRadius.vertical(
                                  bottom: Radius.circular(8),
                                ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.build_circle_outlined,
                              size: 13,
                              color: toolCount > 0
                                  ? JunTheme.primary
                                  : JunTheme.textLight,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Discovered Tools ($toolCount)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: toolCount > 0
                                    ? JunTheme.textDark
                                    : JunTheme.textLight,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 16,
                              color: JunTheme.textMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (isExpanded)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(
                          color: JunTheme.bgCanvas,
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(8),
                          ),
                        ),
                        child: toolCount == 0
                            ? Text(
                                server.isActive
                                    ? (server.isRunning
                                          ? 'No tools registered by this server.'
                                          : 'Server is starting / offline. Waiting for tool discovery.')
                                    : 'Enable this server to initialize and discover tools.',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: JunTheme.textLight,
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: server.tools.map((tool) {
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(
                                        color: JunTheme.border,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.code,
                                              size: 12,
                                              color: JunTheme.primary,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              tool.name,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontFamily: 'monospace',
                                                fontWeight: FontWeight.bold,
                                                color: JunTheme.textDark,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (tool.description.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            tool.description,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: JunTheme.textMedium,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                      ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// Owns its text controllers and disposes them in [State.dispose], i.e. once the route is gone.
/// Disposing them when showDialog's future completed ran while the dialog was still animating out,
/// so its TextFields used already-disposed controllers.
class _AddMcpServerDialog extends StatefulWidget {
  const _AddMcpServerDialog();

  @override
  State<_AddMcpServerDialog> createState() => _AddMcpServerDialogState();
}

class _AddMcpServerDialogState extends State<_AddMcpServerDialog> {
  final nameController = TextEditingController();
  final execController = TextEditingController();
  final argsController = TextEditingController();
  final metadataController = TextEditingController();
  String selectedTransport = 'STDIO';

  @override
  void dispose() {
    nameController.dispose();
    execController.dispose();
    argsController.dispose();
    metadataController.dispose();
    super.dispose();
  }

  Map<String, String> _parseKeyValueLines(String raw) {
    final result = <String, String>{};
    for (final line in raw.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final eqIdx = trimmed.indexOf('=');
      final colonIdx = trimmed.indexOf(':');
      int sepIdx = -1;
      if (eqIdx > 0 && (colonIdx <= 0 || eqIdx < colonIdx)) {
        sepIdx = eqIdx;
      } else if (colonIdx > 0) {
        sepIdx = colonIdx;
      }
      if (sepIdx > 0) {
        final key = trimmed.substring(0, sepIdx).trim();
        final value = trimmed.substring(sepIdx + 1).trim();
        if (key.isNotEmpty) {
          result[key] = value;
        }
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final isStdio = selectedTransport == 'STDIO';
    return AlertDialog(
      title: const Text('Add MCP Server'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Server Name',
                hintText: 'e.g. filesystem',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selectedTransport,
              decoration: const InputDecoration(labelText: 'Transport'),
              items: const [
                DropdownMenuItem(
                  value: 'STDIO',
                  child: Text('STDIO (Local Binary)'),
                ),
                DropdownMenuItem(
                  value: 'SSE',
                  child: Text('SSE (HTTP Event Stream)'),
                ),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    selectedTransport = val;
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: execController,
              decoration: InputDecoration(
                labelText: isStdio
                    ? 'Execution Command / Path'
                    : 'SSE Connection URL',
                hintText: isStdio
                    ? 'e.g. npx'
                    : 'e.g. http://localhost:3000/sse',
              ),
            ),
            if (isStdio) ...[
              const SizedBox(height: 12),
              // One argument per line: commas, spaces and quotes are kept as typed
              // (comma-separated input split arguments like --allow=a,b in two).
              TextField(
                controller: argsController,
                minLines: 3,
                maxLines: 6,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  labelText: 'Arguments (one per line)',
                  hintText:
                      '-y\n@modelcontextprotocol/server-filesystem\n/path',
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: metadataController,
              minLines: 2,
              maxLines: 4,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                labelText: isStdio
                    ? 'Environment Variables (optional, KEY=VALUE per line)'
                    : 'HTTP Headers / Tokens (optional, Key: Value per line)',
                hintText: isStdio
                    ? 'GITHUB_PERSONAL_ACCESS_TOKEN=ghp_xxx'
                    : 'Authorization: Bearer your-token',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final name = nameController.text.trim();
            final path = execController.text.trim();
            final rawArgs = argsController.text;
            final kvMap = _parseKeyValueLines(metadataController.text);

            if (name.isEmpty || path.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please fill out Name and Path fields.'),
                ),
              );
              return;
            }

            final args = isStdio
                ? rawArgs
                      .split('\n')
                      .map((s) => s.trim())
                      .where((s) => s.isNotEmpty)
                      .toList()
                : <String>[];

            final server = MCPServer(
              name: name,
              transport: selectedTransport,
              executionPath: path,
              args: args,
              env: isStdio ? kvMap : const {},
              headers: isStdio ? const {} : kvMap,
              isActive: true,
            );

            context.read<ConfigBloc>().add(AddMCPServer(server));
            Navigator.pop(context);
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}
