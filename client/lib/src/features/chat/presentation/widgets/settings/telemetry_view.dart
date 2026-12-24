// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/core/utils/json_formatter.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';

/// Available time periods for filtering telemetry data.
enum TelemetryPeriod {
  allTime('All Time'),
  today('24 Hours'),
  last7Days('7 Days'),
  last30Days('30 Days');

  final String label;
  const TelemetryPeriod(this.label);
}

/// Renders the Telemetry & Token Usage Dashboard within the Settings modal.
///
/// Supports viewing telemetry across all sessions (global) or scoped to a
/// specific session, with configurable time period filtering (All Time, 24h, 7d, 30d).
class TelemetryView extends StatefulWidget {
  final ChatState chatState;

  const TelemetryView({super.key, required this.chatState});

  @override
  State<TelemetryView> createState() => _TelemetryViewState();
}

class _TelemetryViewState extends State<TelemetryView> {
  late String _selectedSessionId;
  TelemetryPeriod _selectedPeriod = TelemetryPeriod.allTime;

  @override
  void initState() {
    super.initState();
    // Default to active session if available, otherwise empty string for All Sessions (Global)
    _selectedSessionId = widget.chatState.activeSession?.id ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatBloc>().add(LoadSessionTelemetry(_selectedSessionId));
    });
  }

  void _onSessionScopeChanged(String? newSessionId) {
    if (newSessionId == null) return;
    setState(() {
      _selectedSessionId = newSessionId;
    });
    context.read<ChatBloc>().add(LoadSessionTelemetry(newSessionId));
  }

  void _onPeriodChanged(TelemetryPeriod period) {
    setState(() {
      _selectedPeriod = period;
    });
  }

  DateTime _getPeriodCutoff(TelemetryPeriod period) {
    final now = DateTime.now();
    switch (period) {
      case TelemetryPeriod.allTime:
        return DateTime.fromMillisecondsSinceEpoch(0);
      case TelemetryPeriod.today:
        return now.subtract(const Duration(hours: 24));
      case TelemetryPeriod.last7Days:
        return now.subtract(const Duration(days: 7));
      case TelemetryPeriod.last30Days:
        return now.subtract(const Duration(days: 30));
    }
  }

  List<LLMCallTelemetry> _getFilteredLLMCalls(List<LLMCallTelemetry> calls) {
    if (_selectedPeriod == TelemetryPeriod.allTime) return calls;
    final cutoff = _getPeriodCutoff(_selectedPeriod);
    return calls.where((c) {
      if (!c.hasCreatedAt()) return true;
      final dt = c.createdAt!.toLocal();
      return dt.isAfter(cutoff);
    }).toList();
  }

  List<ToolCallTelemetry> _getFilteredToolCalls(List<ToolCallTelemetry> calls) {
    if (_selectedPeriod == TelemetryPeriod.allTime) return calls;
    final cutoff = _getPeriodCutoff(_selectedPeriod);
    return calls.where((t) {
      if (!t.hasCreatedAt()) return true;
      final dt = t.createdAt!.toLocal();
      return dt.isAfter(cutoff);
    }).toList();
  }

  String get _validatedSessionId {
    if (_selectedSessionId.isEmpty) return '';
    final exists =
        widget.chatState.sessions.any((s) => s.id == _selectedSessionId) ||
        (widget.chatState.activeSession?.id == _selectedSessionId);
    return exists ? _selectedSessionId : '';
  }

  @override
  Widget build(BuildContext context) {
    final filteredLLMCalls = _getFilteredLLMCalls(widget.chatState.llmCalls);
    final filteredToolCalls = _getFilteredToolCalls(widget.chatState.toolCalls);

    final totalTokens = filteredLLMCalls.fold<int>(
      0,
      (sum, c) => sum + c.totalTokens,
    );
    final totalPromptTokens = filteredLLMCalls.fold<int>(
      0,
      (sum, c) => sum + c.promptTokens,
    );
    final totalCompletionTokens = filteredLLMCalls.fold<int>(
      0,
      (sum, c) => sum + c.completionTokens,
    );
    final totalLLMDurationMs = filteredLLMCalls.fold<int>(
      0,
      (sum, c) => sum + c.durationMs,
    );
    final totalToolDurationMs = filteredToolCalls.fold<int>(
      0,
      (sum, t) => sum + t.durationMs,
    );

    // Current scope label for header
    final String scopeLabel;
    final effectiveSessionId = _validatedSessionId;
    if (effectiveSessionId.isEmpty) {
      scopeLabel = 'All Sessions (Global)';
    } else {
      final session = widget.chatState.sessions.cast<ChatSession?>().firstWhere(
        (s) => s?.id == effectiveSessionId,
        orElse: () => widget.chatState.activeSession,
      );
      scopeLabel = session?.title.isEmpty ?? true
          ? 'Selected Session'
          : session!.title;
    }

    final allSessions = [
      ...widget.chatState.sessions,
      if (widget.chatState.activeSession != null &&
          !widget.chatState.sessions.any(
            (s) => s.id == widget.chatState.activeSession!.id,
          ))
        widget.chatState.activeSession!,
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Header & Refresh Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Telemetry: $scopeLabel',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: JunTheme.textDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Live token counts, turn latencies, and tool execution history from SQLite',
                    style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: widget.chatState.isLoadingTelemetry
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh, size: 18),
              tooltip: 'Refresh Telemetry',
              onPressed: () {
                context.read<ChatBloc>().add(
                  LoadSessionTelemetry(effectiveSessionId),
                );
              },
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Filter Bar (Scope Dropdown + Period Segmented Chips)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: JunTheme.bgCanvas,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: JunTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Scope Selection Row
              Row(
                children: [
                  const Icon(Icons.tune, size: 16, color: JunTheme.textMedium),
                  const SizedBox(width: 8),
                  const Text(
                    'Scope:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: JunTheme.textDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: JunTheme.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isDense: true,
                          isExpanded: true,
                          value: effectiveSessionId,
                          icon: const Icon(Icons.keyboard_arrow_down, size: 16),
                          style: const TextStyle(
                            fontSize: 12,
                            color: JunTheme.textDark,
                          ),
                          onChanged: _onSessionScopeChanged,
                          items: [
                            const DropdownMenuItem<String>(
                              value: '',
                              child: Text(
                                '🌐 All Sessions (Global)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...allSessions.map(
                              (s) => DropdownMenuItem<String>(
                                value: s.id,
                                child: Text(
                                  '💬 ${s.title.isEmpty ? 'Untitled Session' : s.title}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Period Selection Row
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: JunTheme.textMedium,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Period:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: JunTheme.textDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  ...TelemetryPeriod.values.map((period) {
                    final isSelected = _selectedPeriod == period;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => _onPeriodChanged(period),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? JunTheme.primary : Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isSelected
                                  ? JunTheme.primary
                                  : JunTheme.border,
                            ),
                          ),
                          child: Text(
                            period.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: isSelected
                                  ? Colors.white
                                  : JunTheme.textDark,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Summary Metric Cards
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'Total Tokens',
                value: '$totalTokens',
                subtitle:
                    '$totalPromptTokens prompt · $totalCompletionTokens completion',
                icon: Icons.toll_outlined,
                color: JunTheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'LLM Latency',
                value: '$totalLLMDurationMs ms',
                subtitle: '${filteredLLMCalls.length} model invocations',
                icon: Icons.timer_outlined,
                color: Colors.teal,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Tool Execution',
                value: '$totalToolDurationMs ms',
                subtitle: '${filteredToolCalls.length} tool calls',
                icon: Icons.terminal_outlined,
                color: Colors.deepPurple,
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Section: LLM Turn Breakdown
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'LLM Invocations',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: JunTheme.textDark,
              ),
            ),
            Text(
              '${filteredLLMCalls.length} records',
              style: const TextStyle(fontSize: 11, color: JunTheme.textMedium),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (filteredLLMCalls.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: JunTheme.bgCanvas,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: JunTheme.border),
            ),
            child: Center(
              child: Text(
                _selectedPeriod == TelemetryPeriod.allTime
                    ? 'No LLM calls recorded for the selected scope.'
                    : 'No LLM calls recorded within ${_selectedPeriod.label.toLowerCase()}.',
                style: const TextStyle(
                  fontSize: 12,
                  color: JunTheme.textMedium,
                ),
              ),
            ),
          )
        else
          ...filteredLLMCalls.map((c) => _buildLLMCallTile(c)),

        const SizedBox(height: 24),

        // Section: Tool Calls Breakdown
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Tool Invocations & Performance',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: JunTheme.textDark,
              ),
            ),
            Text(
              '${filteredToolCalls.length} records',
              style: const TextStyle(fontSize: 11, color: JunTheme.textMedium),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (filteredToolCalls.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: JunTheme.bgCanvas,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: JunTheme.border),
            ),
            child: Center(
              child: Text(
                _selectedPeriod == TelemetryPeriod.allTime
                    ? 'No tool calls executed for the selected scope.'
                    : 'No tool calls executed within ${_selectedPeriod.label.toLowerCase()}.',
                style: const TextStyle(
                  fontSize: 12,
                  color: JunTheme.textMedium,
                ),
              ),
            ),
          )
        else
          ...filteredToolCalls.map((t) => _buildToolCallTile(t)),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: JunTheme.bgCanvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: JunTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: JunTheme.textMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10, color: JunTheme.textLight),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildLLMCallTile(LLMCallTelemetry call) {
    String timestampStr = '';
    if (call.hasCreatedAt()) {
      final dt = call.createdAt!.toLocal();
      timestampStr =
          '${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: JunTheme.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: JunTheme.primaryLight,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              call.model.isEmpty ? 'gemini-2.0-flash' : call.model,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: JunTheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${call.totalTokens} tokens (${call.promptTokens} in / ${call.completionTokens} out)',
              style: const TextStyle(fontSize: 12, color: JunTheme.textDark),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          if (timestampStr.isNotEmpty) ...[
            Text(
              timestampStr,
              style: const TextStyle(fontSize: 10, color: JunTheme.textLight),
            ),
            const SizedBox(width: 12),
          ],
          Text(
            '${call.durationMs} ms',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.teal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolCallTile(ToolCallTelemetry tool) {
    final isSuccess = tool.status == 'SUCCESS';
    final statusColor = isSuccess
        ? Colors.green
        : tool.status == 'TIMEOUT'
        ? Colors.amber
        : Colors.red;

    final prettyArgs = formatPrettyJson(tool.arguments);

    String timestampStr = '';
    if (tool.hasCreatedAt()) {
      final dt = tool.createdAt!.toLocal();
      timestampStr =
          '${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: JunTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tool.toolName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: JunTheme.textDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  tool.status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
              const Spacer(),
              if (timestampStr.isNotEmpty) ...[
                Text(
                  timestampStr,
                  style: const TextStyle(
                    fontSize: 10,
                    color: JunTheme.textLight,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Text(
                '${tool.durationMs} ms',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: JunTheme.textMedium,
                ),
              ),
            ],
          ),
          if (tool.arguments.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: JunTheme.bgCanvas,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                prettyArgs,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  fontFamily: 'monospace',
                  color: JunTheme.textDark,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
