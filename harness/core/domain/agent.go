// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

// ToolDefinition represents the schema description of a function an agent can request.
type ToolDefinition struct {
	Name        string
	Description string
	InputSchema string // JSON Schema definition
}

// Agent represents an orchestration persona capable of recursive task execution.
type Agent struct {
	ID                 string
	Name               string
	SystemInstructions string
	AllowedTools       []ToolDefinition
}
