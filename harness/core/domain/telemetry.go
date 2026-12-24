// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

import "time"

type ToolCallStatus string

const (
	StatusSuccess ToolCallStatus = "SUCCESS"
	StatusFailure ToolCallStatus = "FAILURE"
	StatusTimeout ToolCallStatus = "TIMEOUT"
	// StatusRejected marks a tool call the user denied at the human-in-the-loop gate. It is only
	// streamed to the client: the tool_telemetry CHECK constraint does not allow it, so it is
	// persisted as StatusFailure.
	StatusRejected ToolCallStatus = "REJECTED"
)

// LLMCallTelemetry records the duration, token counts, and target model of an LLM roundtrip.
type LLMCallTelemetry struct {
	ID               string // UUID v4
	SessionID        string // Optional (empty string if not tied to a session)
	Model            string // Model identifier (e.g. gemini-1.5-pro)
	PromptTokens     int
	CompletionTokens int
	TotalTokens      int
	DurationMs       int64
	CreatedAt        time.Time
}

// ToolCallTelemetry records details about an MCP tool execution.
type ToolCallTelemetry struct {
	ID         string // UUID v4
	SessionID  string // Optional
	LLMCallID  string // Optional: links back to the prompting LLM Call
	ToolName   string
	Arguments  string // JSON string representation
	Status     ToolCallStatus
	DurationMs int64
	CreatedAt  time.Time
}
