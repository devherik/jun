// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package llm

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"strings"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

// OllamaMessage represents a chat message formatted for the Ollama /api/chat endpoint.
type OllamaMessage struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

// OllamaRequest represents the request payload sent to Ollama /api/chat.
type OllamaRequest struct {
	Model    string          `json:"model"`
	Messages []OllamaMessage `json:"messages"`
	Stream   bool            `json:"stream"`
}

// OllamaChunk represents an incremental JSON stream chunk from Ollama /api/chat.
type OllamaChunk struct {
	Message struct {
		Role    string `json:"role"`
		Content string `json:"content"`
	} `json:"message"`
	Done            bool `json:"done"`
	PromptEvalCount int  `json:"prompt_eval_count"`
	EvalCount       int  `json:"eval_count"`
}

// OllamaProvider implements the Provider interface for local or remote Ollama endpoints.
type OllamaProvider struct {
	httpClient        *http.Client
	inactivityTimeout time.Duration
}

// NewOllamaProvider creates a new OllamaProvider instance.
func NewOllamaProvider(httpClient *http.Client) *OllamaProvider {
	if httpClient == nil {
		httpClient = NewDefaultHTTPClient()
	}
	return &OllamaProvider{
		httpClient:        httpClient,
		inactivityTimeout: DefaultInactivityTimeout,
	}
}

// WithInactivityTimeout overrides the maximum allowed duration between streaming chunks.
func (p *OllamaProvider) WithInactivityTimeout(d time.Duration) *OllamaProvider {
	p.inactivityTimeout = d
	return p
}

// Generate routes content generation requests to the Ollama /api/chat API.
func (p *OllamaProvider) Generate(
	ctx context.Context,
	provider *domain.LLMProviderConfig,
	modelName string,
	systemInstruction string,
	history []*domain.Message,
	tools []domain.ToolDefinition,
	onToken usecase.TokenStreamFunc,
) (*usecase.LLMDecision, error) {
	baseURL := provider.BaseURL
	if baseURL == "" {
		baseURL = "http://localhost:11434"
	}
	baseURL = strings.TrimSuffix(baseURL, "/")

	apiURL := fmt.Sprintf("%s/api/chat", baseURL)

	var messages []OllamaMessage
	if systemInstruction != "" {
		messages = append(messages, OllamaMessage{
			Role:    "system",
			Content: systemInstruction,
		})
	}

	for _, msg := range history {
		role := "user"
		switch msg.Sender {
		case domain.SenderUser:
			role = "user"
		case domain.SenderAgent:
			role = "assistant"
		case domain.SenderTool:
			role = "tool"
		}
		messages = append(messages, OllamaMessage{
			Role:    role,
			Content: msg.Content,
		})
	}

	reqPayload := OllamaRequest{
		Model:    modelName,
		Messages: messages,
		Stream:   true,
	}

	reqBytes, err := json.Marshal(reqPayload)
	if err != nil {
		return nil, fmt.Errorf("failed to marshal ollama request payload: %w", err)
	}

	req, err := http.NewRequestWithContext(ctx, "POST", apiURL, bytes.NewBuffer(reqBytes))
	if err != nil {
		return nil, fmt.Errorf("failed to create ollama http request: %w", err)
	}
	req.Header.Set("Content-Type", "application/json")

	resp, err := p.httpClient.Do(req)
	if err != nil {
		return nil, fmt.Errorf("ollama http request failed: %w", err)
	}
	respBody := NewInactivityReader(resp.Body, p.inactivityTimeout)
	defer respBody.Close()

	if resp.StatusCode != http.StatusOK {
		body, _ := io.ReadAll(respBody)
		return nil, fmt.Errorf("ollama API returned status %d: %s", resp.StatusCode, string(body))
	}

	scanner := bufio.NewScanner(respBody)
	var accumulatedText strings.Builder
	var usage usecase.LLMUsage
	var hasContent bool

	for scanner.Scan() {
		line := scanner.Bytes()
		if len(line) == 0 {
			continue
		}

		var chunk OllamaChunk
		if err := json.Unmarshal(line, &chunk); err != nil {
			continue
		}

		if chunk.Message.Content != "" {
			hasContent = true
			accumulatedText.WriteString(chunk.Message.Content)
			if onToken != nil {
				onToken(chunk.Message.Content)
			}
		}

		if chunk.Done {
			usage.PromptTokens = chunk.PromptEvalCount
			usage.CompletionTokens = chunk.EvalCount
			usage.TotalTokens = chunk.PromptEvalCount + chunk.EvalCount
		}
	}

	if err := scanner.Err(); err != nil {
		if errors.Is(err, ErrStreamTimeout) {
			return nil, fmt.Errorf("%w: %v", usecase.ErrStreamTimeout, err)
		}
		return nil, fmt.Errorf("error reading ollama stream: %w", err)
	}

	if !hasContent {
		return nil, fmt.Errorf("ollama API returned empty response")
	}

	dec := &usecase.LLMDecision{
		Type:  usecase.DecisionFinalizeResponse,
		Token: accumulatedText.String(),
		Usage: usage,
	}
	return dec, nil
}
