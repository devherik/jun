// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jun_client/src/core/theme/theme.dart';

import '../../domain/tool_execution_step.dart';

/// Interactive card presenting agent reasoning, tool invocations, arguments, and raw execution data.
///
/// Features a collapsed summary badge by default with one-click expansion to inspect detailed JSON and latencies.
class SecondaryThoughtsCard extends StatefulWidget {
  final List<ToolExecutionStep> toolSteps;
  final bool isStreaming;
  final bool initiallyExpanded;

  const SecondaryThoughtsCard({
    super.key,
    required this.toolSteps,
    this.isStreaming = false,
    this.initiallyExpanded = false,
  });

  @override
  State<SecondaryThoughtsCard> createState() => _SecondaryThoughtsCardState();
}

class _SecondaryThoughtsCardState extends State<SecondaryThoughtsCard> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.isStreaming || widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(covariant SecondaryThoughtsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isStreaming && !oldWidget.isStreaming) {
      _isExpanded = true;
    }
  }

  int get _totalDurationMs =>
      widget.toolSteps.fold(0, (sum, s) => sum + (s.durationMs ?? 0));

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.toolSteps.isEmpty) {
      return const SizedBox.shrink();
    }

    final hasRunningTools = widget.toolSteps.any(
      (s) => s.status == ToolExecutionStatus.executing,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: JunTheme.bgCanvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasRunningTools
              ? Colors.amber.shade300
              : JunTheme.border.withValues(alpha: 0.8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Collapsible Summary Header Bar
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: hasRunningTools
                          ? Colors.amber.shade100
                          : JunTheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: hasRunningTools
                        ? Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.amber.shade800,
                            ),
                          )
                        : const Icon(
                            Icons.psychology_outlined,
                            size: 13,
                            color: JunTheme.primary,
                          ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Secondary Thoughts & Tool Invocations',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: hasRunningTools
                          ? Colors.amber.shade900
                          : JunTheme.textDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: JunTheme.border),
                    ),
                    child: Text(
                      '${widget.toolSteps.length} ${widget.toolSteps.length == 1 ? 'tool' : 'tools'}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: JunTheme.textMedium,
                      ),
                    ),
                  ),
                  if (_totalDurationMs > 0) ...[
                    const SizedBox(width: 6),
                    Text(
                      '• ${_totalDurationMs}ms',
                      style: const TextStyle(
                        fontSize: 11,
                        color: JunTheme.textLight,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 18,
                    color: JunTheme.textMedium,
                  ),
                ],
              ),
            ),
          ),

          // 2. Expanded Detail Steps
          if (_isExpanded) ...[
            const Divider(height: 1, color: JunTheme.border),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: widget.toolSteps.map((step) {
                  return _buildToolStepItem(context, step);
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildToolStepItem(BuildContext context, ToolExecutionStep step) {
    final isExecuting = step.status == ToolExecutionStatus.executing;
    final isSuccess = step.status == ToolExecutionStatus.success;
    final isRejected = step.status == ToolExecutionStatus.rejected;

    Color badgeBgColor;
    Color badgeTextColor;
    String badgeText;

    if (isExecuting) {
      badgeBgColor = Colors.amber.shade100;
      badgeTextColor = Colors.amber.shade900;
      badgeText = 'Running';
    } else if (isSuccess) {
      badgeBgColor = Colors.green.shade50;
      badgeTextColor = Colors.green.shade700;
      badgeText = 'Success';
    } else if (isRejected) {
      badgeBgColor = Colors.orange.shade50;
      badgeTextColor = Colors.orange.shade800;
      badgeText = 'Rejected';
    } else {
      badgeBgColor = Colors.red.shade50;
      badgeTextColor = Colors.red.shade700;
      badgeText = 'Failed';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: JunTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Icon(
                  Icons.terminal_rounded,
                  size: 14,
                  color: JunTheme.primary.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    step.toolName,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: JunTheme.textDark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBgColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: badgeTextColor,
                    ),
                  ),
                ),
                if (step.durationMs != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${step.durationMs}ms',
                    style: const TextStyle(
                      fontSize: 10,
                      color: JunTheme.textLight,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Step Body: Arguments and Raw Result
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Arguments
                Row(
                  children: [
                    const Text(
                      'Arguments',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: JunTheme.textMedium,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => _copyToClipboard(
                        context,
                        step.formattedArguments,
                        'Arguments',
                      ),
                      borderRadius: BorderRadius.circular(4),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.copy_rounded,
                              size: 11,
                              color: JunTheme.textLight,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Copy',
                              style: TextStyle(
                                fontSize: 10,
                                color: JunTheme.textLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: SelectableText(
                    step.formattedArguments,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 11,
                      color: const Color(0xFFE2E8F0),
                      height: 1.4,
                    ),
                  ),
                ),

                // Result / Raw Output if present
                if (step.result != null && step.result!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text(
                        'Raw Output / Return Data',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: JunTheme.textMedium,
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => _copyToClipboard(
                          context,
                          step.formattedResult ?? step.result!,
                          'Output',
                        ),
                        borderRadius: BorderRadius.circular(4),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.copy_rounded,
                                size: 11,
                                color: JunTheme.textLight,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Copy',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: JunTheme.textLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        step.formattedResult ?? step.result!,
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 11,
                          color: const Color(0xFF94A3B8),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
