// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"database/sql"
	"fmt"
	"time"

	"github.com/devherik/jun-harness/core/domain"
)

// TelemetryRepository implements the usecase.TelemetryRepository interface using SQLite.
type TelemetryRepository struct {
	db *sql.DB
}

// NewTelemetryRepository creates a new TelemetryRepository.
func NewTelemetryRepository(db *sql.DB) *TelemetryRepository {
	return &TelemetryRepository{db: db}
}

// LogLLMCall writes an LLM telemetry record to the database.
func (r *TelemetryRepository) LogLLMCall(ctx context.Context, log *domain.LLMCallTelemetry) error {
	query := `
INSERT INTO llm_telemetry (id, session_id, model, prompt_tokens, completion_tokens, total_tokens, duration_ms, created_at)
VALUES (?, ?, ?, ?, ?, ?, ?, ?);
`
	var sessionIDVal any = log.SessionID
	if log.SessionID == "" {
		sessionIDVal = nil
	}

	_, err := r.db.ExecContext(ctx, query,
		log.ID,
		sessionIDVal,
		log.Model,
		log.PromptTokens,
		log.CompletionTokens,
		log.TotalTokens,
		log.DurationMs,
		log.CreatedAt,
	)
	if err != nil {
		return fmt.Errorf("failed to log LLM call: %w", err)
	}
	return nil
}

// LogToolCall writes an MCP tool execution record to the database.
func (r *TelemetryRepository) LogToolCall(ctx context.Context, log *domain.ToolCallTelemetry) error {
	query := `
INSERT INTO tool_telemetry (id, session_id, llm_call_id, tool_name, arguments, status, duration_ms, created_at)
VALUES (?, ?, ?, ?, ?, ?, ?, ?);
`
	var sessionIDVal any = log.SessionID
	if log.SessionID == "" {
		sessionIDVal = nil
	}
	var llmCallIDVal any = log.LLMCallID
	if log.LLMCallID == "" {
		llmCallIDVal = nil
	}

	_, err := r.db.ExecContext(ctx, query,
		log.ID,
		sessionIDVal,
		llmCallIDVal,
		log.ToolName,
		log.Arguments,
		string(log.Status),
		log.DurationMs,
		log.CreatedAt,
	)
	if err != nil {
		return fmt.Errorf("failed to log tool call: %w", err)
	}
	return nil
}

// GetLLMCalls retrieves aggregated token and duration telemetry by model for a session (or all sessions if sessionID is empty).
func (r *TelemetryRepository) GetLLMCalls(ctx context.Context, sessionID string) ([]*domain.LLMCallTelemetry, error) {
	query := `
SELECT 
    COALESCE(MAX(id), ''),
    COALESCE(session_id, ''),
    model,
    COALESCE(SUM(prompt_tokens), 0),
    COALESCE(SUM(completion_tokens), 0),
    COALESCE(SUM(total_tokens), 0),
    COALESCE(SUM(duration_ms), 0),
    COALESCE(MAX(created_at), CURRENT_TIMESTAMP)
FROM llm_telemetry
WHERE (? = '' OR session_id = ?)
GROUP BY model
ORDER BY MAX(created_at) DESC;
`
	rows, err := r.db.QueryContext(ctx, query, sessionID, sessionID)
	if err != nil {
		return nil, fmt.Errorf("failed to get LLM calls: %w", err)
	}
	defer rows.Close()

	var calls []*domain.LLMCallTelemetry
	for rows.Next() {
		var call domain.LLMCallTelemetry
		var sessionIDVal sql.NullString
		var createdAtRaw any
		err := rows.Scan(
			&call.ID,
			&sessionIDVal,
			&call.Model,
			&call.PromptTokens,
			&call.CompletionTokens,
			&call.TotalTokens,
			&call.DurationMs,
			&createdAtRaw,
		)
		if err != nil {
			return nil, fmt.Errorf("failed to scan LLM call: %w", err)
		}
		if sessionIDVal.Valid {
			call.SessionID = sessionIDVal.String
		}
		if t, ok := createdAtRaw.(time.Time); ok {
			call.CreatedAt = t
		} else if s, ok := createdAtRaw.(string); ok {
			if parsed, err := time.Parse(time.RFC3339, s); err == nil {
				call.CreatedAt = parsed
			} else if parsed, err := time.Parse("2006-01-02 15:04:05", s); err == nil {
				call.CreatedAt = parsed
			} else if parsed, err := time.Parse("2006-01-02T15:04:05Z", s); err == nil {
				call.CreatedAt = parsed
			}
		}
		calls = append(calls, &call)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error during LLM telemetry rows scan: %w", err)
	}
	return calls, nil
}

// GetToolCalls retrieves all tool executions associated with a session (or all sessions if sessionID is empty).
func (r *TelemetryRepository) GetToolCalls(ctx context.Context, sessionID string) ([]*domain.ToolCallTelemetry, error) {
	query := `
SELECT id, session_id, llm_call_id, tool_name, arguments, status, duration_ms, created_at
FROM tool_telemetry
WHERE (? = '' OR session_id = ?)
ORDER BY created_at ASC;
`
	rows, err := r.db.QueryContext(ctx, query, sessionID, sessionID)
	if err != nil {
		return nil, fmt.Errorf("failed to get tool calls: %w", err)
	}
	defer rows.Close()

	var calls []*domain.ToolCallTelemetry
	for rows.Next() {
		var call domain.ToolCallTelemetry
		var sessionIDVal sql.NullString
		var llmCallIDVal sql.NullString
		var statusStr string
		err := rows.Scan(
			&call.ID,
			&sessionIDVal,
			&llmCallIDVal,
			&call.ToolName,
			&call.Arguments,
			&statusStr,
			&call.DurationMs,
			&call.CreatedAt,
		)
		if err != nil {
			return nil, fmt.Errorf("failed to scan tool call: %w", err)
		}
		if sessionIDVal.Valid {
			call.SessionID = sessionIDVal.String
		}
		if llmCallIDVal.Valid {
			call.LLMCallID = llmCallIDVal.String
		}
		call.Status = domain.ToolCallStatus(statusStr)
		calls = append(calls, &call)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error during tool telemetry rows scan: %w", err)
	}
	return calls, nil
}

// GetToolCallsByLLMCall retrieves all tool calls triggered by a specific LLM invocation.
func (r *TelemetryRepository) GetToolCallsByLLMCall(ctx context.Context, llmCallID string) ([]*domain.ToolCallTelemetry, error) {
	query := `
SELECT id, session_id, llm_call_id, tool_name, arguments, status, duration_ms, created_at
FROM tool_telemetry
WHERE llm_call_id = ?
ORDER BY created_at ASC;
`
	rows, err := r.db.QueryContext(ctx, query, llmCallID)
	if err != nil {
		return nil, fmt.Errorf("failed to get tool calls by LLM call: %w", err)
	}
	defer rows.Close()

	var calls []*domain.ToolCallTelemetry
	for rows.Next() {
		var call domain.ToolCallTelemetry
		var sessionIDVal sql.NullString
		var llmCallIDVal sql.NullString
		var statusStr string
		err := rows.Scan(
			&call.ID,
			&sessionIDVal,
			&llmCallIDVal,
			&call.ToolName,
			&call.Arguments,
			&statusStr,
			&call.DurationMs,
			&call.CreatedAt,
		)
		if err != nil {
			return nil, fmt.Errorf("failed to scan tool call: %w", err)
		}
		if sessionIDVal.Valid {
			call.SessionID = sessionIDVal.String
		}
		if llmCallIDVal.Valid {
			call.LLMCallID = llmCallIDVal.String
		}
		call.Status = domain.ToolCallStatus(statusStr)
		calls = append(calls, &call)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error during tool telemetry rows scan: %w", err)
	}
	return calls, nil
}
