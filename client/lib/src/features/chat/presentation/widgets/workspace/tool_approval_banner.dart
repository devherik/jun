// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/core/utils/json_formatter.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';

/// Renders a security banner prompting the user to approve or deny an MCP tool call (HITL).
class ToolApprovalBanner extends StatelessWidget {
  final ToolApprovalRequiredEvent approval;

  const ToolApprovalBanner({super.key, required this.approval});

  @override
  Widget build(BuildContext context) {
    final isTerminal = approval.toolName == 'run_terminal_command';
    final formattedArgs = formatPrettyJson(approval.arguments);
    String? commandPreview;
    try {
      final parsed = json.decode(approval.arguments);
      if (parsed is Map && parsed.containsKey('command')) {
        commandPreview = parsed['command']?.toString();
      }
    } on FormatException {
      // Not JSON: no command preview, the raw arguments are shown as is.
    }

    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Container(
        decoration: BoxDecoration(
          color: isTerminal ? Colors.amber.shade50 : Colors.amber.shade50,
          border: Border.all(color: Colors.amber.shade300),
          borderRadius: BorderRadius.circular(12),
          boxShadow: JunTheme.softShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    isTerminal
                        ? Icons.terminal_outlined
                        : Icons.security_outlined,
                    color: Colors.amber.shade900,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isTerminal
                        ? 'Terminal Command Approval Required'
                        : 'Tool Call Approval Required',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber.shade900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              RichText(
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 13,
                    color: JunTheme.textDark,
                  ),
                  children: [
                    const TextSpan(text: 'The agent wants to execute '),
                    TextSpan(
                      text: isTerminal ? 'terminal command' : 'tool ',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    TextSpan(
                      text: approval.toolName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: JunTheme.primary,
                      ),
                    ),
                    if (approval.mcpServerName.isNotEmpty &&
                        approval.mcpServerName != 'standard') ...[
                      const TextSpan(text: ' on server '),
                      TextSpan(
                        text: approval.mcpServerName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isTerminal && commandPreview != null
                    ? 'Command:'
                    : 'Arguments:',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: JunTheme.textMedium,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(10),
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: isTerminal
                      ? const Color(0xFF1E1E1E)
                      : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    isTerminal && commandPreview != null
                        ? commandPreview
                        : formattedArgs,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: isTerminal
                          ? const Color(0xFFD4D4D4)
                          : JunTheme.textDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      context.read<ChatBloc>().add(
                        ResolveToolApproval(
                          approvalId: approval.approvalId,
                          approved: false,
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    child: const Text('Deny / Abort'),
                  ),
                  if (isTerminal) ...[
                    OutlinedButton(
                      onPressed: () {
                        context.read<ChatBloc>().add(
                          ResolveToolApproval(
                            approvalId: approval.approvalId,
                            approved: true,
                            markSafe: false,
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: JunTheme.primary,
                        side: const BorderSide(color: JunTheme.primary),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      child: const Text('Approve Once'),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.read<ChatBloc>().add(
                          ResolveToolApproval(
                            approvalId: approval.approvalId,
                            approved: true,
                            markSafe: true,
                          ),
                        );
                      },
                      icon: const Icon(Icons.verified_user_outlined, size: 16),
                      label: const Text('Approve & Mark Safe'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: JunTheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        elevation: 0,
                      ),
                    ),
                  ] else ...[
                    ElevatedButton(
                      onPressed: () {
                        context.read<ChatBloc>().add(
                          ResolveToolApproval(
                            approvalId: approval.approvalId,
                            approved: true,
                            markSafe: false,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: JunTheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        elevation: 0,
                      ),
                      child: const Text('Approve & Resume'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
