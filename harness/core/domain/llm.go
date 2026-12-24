// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

import "errors"

var (
	ErrProviderNotFound = errors.New("provider not found")
	ErrModelNotFound    = errors.New("model not found")
	ErrInvalidMaskedKey = errors.New("api_key contains invalid masked characters")
)

type LLMProvider string

const (
	ProviderGemini    LLMProvider = "GEMINI"
	ProviderOpenAI    LLMProvider = "OPENAI"
	ProviderAnthropic LLMProvider = "ANTHROPIC"
	ProviderOllama    LLMProvider = "OLLAMA"
	ProviderCustom    LLMProvider = "CUSTOM"
)

// LLMProviderConfig contains credentials and connection details for active LLM providers.
type LLMProviderConfig struct {
	ID       string // UUID v4
	Provider LLMProvider
	APIKey   string
	BaseURL  string // Optional endpoint override
	IsActive bool
}

// LLMModel represents a specific model configuration associated with an LLM provider.
type LLMModel struct {
	ID          string // UUID v4
	ProviderID  string // Foreign key to LLMProviderConfig.ID
	ModelName   string // e.g. "gemini-2.0-flash", "llama3.1:8b"
	DisplayName string // e.g. "Gemini 2.0 Flash", "Llama 3.1 8B"
	IsActive    bool
	CreatedAt   string
}
