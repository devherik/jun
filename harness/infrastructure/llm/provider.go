// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package llm

import (
	"context"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

// Provider represents a decoupled LLM provider implementation (e.g., Gemini, Ollama).
type Provider interface {
	// Generate generates a response, handling model-specific streaming and tool calls.
	Generate(
		ctx context.Context,
		provider *domain.LLMProviderConfig,
		modelName string,
		systemInstruction string,
		history []*domain.Message,
		tools []domain.ToolDefinition,
		onToken usecase.TokenStreamFunc,
	) (*usecase.LLMDecision, error)
}
