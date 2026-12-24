// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';

/// Shows a bottom sheet listing available tools for inline `@tool` mentioning.
void showToolMentionSheet(
  BuildContext context, {
  required ValueChanged<String> onToolSelected,
}) {
  final configState = context.read<ConfigBloc>().state;
  final activeMcp = configState.activeMcpServers;

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetCtx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.alternate_email,
                    size: 18,
                    color: JunTheme.primary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Insert Tool Mention (@tool)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: JunTheme.textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Select a tool or capability to reference directly in your prompt.',
                style: TextStyle(fontSize: 12, color: JunTheme.textMedium),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.search, color: JunTheme.primary),
                title: const Text(
                  '@search_documents',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Query indexed local RAG knowledge base',
                  style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                ),
                onTap: () {
                  onToolSelected('@search_documents ');
                  Navigator.of(sheetCtx).pop();
                },
              ),
              if (activeMcp.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'No active MCP servers connected. Enable them in Settings.',
                    style: TextStyle(
                      fontSize: 11,
                      color: JunTheme.textMedium,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                )
              else
                ...activeMcp.map(
                  (server) => ListTile(
                    leading: const Icon(
                      Icons.extension_outlined,
                      color: Colors.teal,
                    ),
                    title: Text(
                      '@${server.name}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'MCP Server (${server.transport})',
                      style: const TextStyle(
                        fontSize: 11,
                        color: JunTheme.textMedium,
                      ),
                    ),
                    onTap: () {
                      onToolSelected('@${server.name} ');
                      Navigator.of(sheetCtx).pop();
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
