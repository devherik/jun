// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package llm

import (
	"encoding/json"
	"strings"

	"github.com/devherik/jun-harness/core/domain"
)

// GeminiRequest represents the request payload structure for the Gemini generateContent API.
type GeminiRequest struct {
	Contents          []GeminiContent         `json:"contents"`
	SystemInstruction *GeminiInstruction      `json:"systemInstruction,omitempty"`
	Tools             []GeminiTool            `json:"tools,omitempty"`
	GenerationConfig  *GeminiGenerationConfig `json:"generationConfig,omitempty"`
}

type GeminiGenerationConfig struct {
	ThinkingConfig *GeminiThinkingConfig `json:"thinkingConfig,omitempty"`
}

type GeminiThinkingConfig struct {
	ThinkingBudget *int `json:"thinkingBudget,omitempty"`
}

type GeminiContent struct {
	Role  string       `json:"role"`
	Parts []GeminiPart `json:"parts"`
}

type GeminiPart struct {
	Text             string                  `json:"text,omitempty"`
	ThoughtSignature string                  `json:"thought_signature,omitempty"`
	FunctionCall     *GeminiFunctionCall     `json:"functionCall,omitempty"`
	FunctionResponse *GeminiFunctionResponse `json:"functionResponse,omitempty"`
}

type GeminiFunctionCall struct {
	Name string          `json:"name"`
	Args json.RawMessage `json:"args"`
}

type GeminiFunctionResponse struct {
	Name     string         `json:"name"`
	Response map[string]any `json:"response"`
}

type GeminiInstruction struct {
	Parts []GeminiPart `json:"parts"`
}

type GeminiTool struct {
	FunctionDeclarations []GeminiFunctionDecl `json:"functionDeclarations"`
}

type GeminiFunctionDecl struct {
	Name        string        `json:"name"`
	Description string        `json:"description"`
	Parameters  *GeminiSchema `json:"parameters,omitempty"`
}

type GeminiSchema struct {
	Type        string                  `json:"type"` // Must be uppercase: OBJECT, STRING, etc.
	Properties  map[string]GeminiSchema `json:"properties,omitempty"`
	Required    []string                `json:"required,omitempty"`
	Description string                  `json:"description,omitempty"`
}

// MapSchemaToGemini parses a standard JSON schema into a Gemini-compatible uppercase type schema.
func MapSchemaToGemini(rawSchema string) (*GeminiSchema, error) {
	if rawSchema == "" {
		return nil, nil
	}
	var raw map[string]any
	if err := json.Unmarshal([]byte(rawSchema), &raw); err != nil {
		return nil, err
	}
	return parseRawSchema(raw), nil
}

func parseRawSchema(raw map[string]any) *GeminiSchema {
	if raw == nil {
		return nil
	}
	s := &GeminiSchema{}
	if t, ok := raw["type"].(string); ok {
		s.Type = strings.ToUpper(t)
	}
	if desc, ok := raw["description"].(string); ok {
		s.Description = desc
	}
	if req, ok := raw["required"].([]any); ok {
		for _, r := range req {
			if str, ok := r.(string); ok {
				s.Required = append(s.Required, str)
			}
		}
	}
	if props, ok := raw["properties"].(map[string]any); ok {
		s.Properties = make(map[string]GeminiSchema)
		for k, v := range props {
			if propMap, ok := v.(map[string]any); ok {
				sub := parseRawSchema(propMap)
				if sub != nil {
					s.Properties[k] = *sub
				}
			}
		}
	}
	return s
}

// MapToolsToGemini converts domain tool definitions into Gemini tool descriptors.
func MapToolsToGemini(tools []domain.ToolDefinition) []GeminiTool {
	if len(tools) == 0 {
		return nil
	}

	var decls []GeminiFunctionDecl
	for _, t := range tools {
		schema, _ := MapSchemaToGemini(t.InputSchema)
		decls = append(decls, GeminiFunctionDecl{
			Name:        t.Name,
			Description: t.Description,
			Parameters:  schema,
		})
	}

	return []GeminiTool{
		{FunctionDeclarations: decls},
	}
}
