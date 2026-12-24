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
	"log/slog"
	"math/rand"
	"net/http"
	"net/url"
	"strings"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

// GeminiResponse represents the raw response structure returned by Gemini's generateContent API.
type GeminiResponse struct {
	Candidates []struct {
		Content struct {
			Parts []struct {
				Text                  string `json:"text"`
				ThoughtSignature      string `json:"thought_signature"`
				ThoughtSignatureCamel string `json:"thoughtSignature"`
				FunctionCall          *struct {
					Name                  string          `json:"name"`
					Args                  json.RawMessage `json:"args"`
					ThoughtSignature      string          `json:"thought_signature"`
					ThoughtSignatureCamel string          `json:"thoughtSignature"`
				} `json:"functionCall"`
			} `json:"parts"`
		} `json:"content"`
	} `json:"candidates"`
	UsageMetadata *struct {
		PromptTokenCount     int `json:"promptTokenCount"`
		CandidatesTokenCount int `json:"candidatesTokenCount"`
		TotalTokenCount      int `json:"totalTokenCount"`
	} `json:"usageMetadata"`
}

// GeminiProvider implements the Provider interface for Google Gemini APIs.
type GeminiProvider struct {
	httpClient        *http.Client
	retryBaseDelay    time.Duration
	maxRetries        int
	inactivityTimeout time.Duration
}

// NewGeminiProvider creates a new GeminiProvider instance.
func NewGeminiProvider(httpClient *http.Client) *GeminiProvider {
	if httpClient == nil {
		httpClient = NewDefaultHTTPClient()
	}
	return &GeminiProvider{
		httpClient:        httpClient,
		retryBaseDelay:    1 * time.Second,
		maxRetries:        3,
		inactivityTimeout: DefaultInactivityTimeout,
	}
}

// WithInactivityTimeout overrides the maximum allowed duration between streaming tokens.
func (p *GeminiProvider) WithInactivityTimeout(d time.Duration) *GeminiProvider {
	p.inactivityTimeout = d
	return p
}

// WithRetryConfig configures custom backoff delay and max retry attempts (useful for testing or fine tuning).
func (p *GeminiProvider) WithRetryConfig(baseDelay time.Duration, maxRetries int) *GeminiProvider {
	p.retryBaseDelay = baseDelay
	p.maxRetries = maxRetries
	return p
}

func isTransientStatus(code int) bool {
	return code == http.StatusServiceUnavailable || // 503
		code == http.StatusTooManyRequests || // 429
		code == http.StatusInternalServerError || // 500
		code == http.StatusBadGateway || // 502
		code == http.StatusGatewayTimeout // 504
}

func calculateBackoff(baseDelay time.Duration, attempt int) time.Duration {
	mult := 1 << attempt
	delay := baseDelay * time.Duration(mult)
	jitter := time.Duration(rand.Int63n(int64(delay/4 + 1)))
	return delay + jitter
}

// Generate routes content generation requests to the Google Gemini API.
func (p *GeminiProvider) Generate(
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
		baseURL = "https://generativelanguage.googleapis.com"
	}
	baseURL = strings.TrimSuffix(baseURL, "/")

	// The API key travels in the x-goog-api-key header, never in the URL: *url.Error embeds the full
	// request URL, so a query-string key would leak into logs and errors returned to the client.
	apiURL := fmt.Sprintf("%s/v1beta/models/%s:streamGenerateContent?alt=sse",
		baseURL, url.PathEscape(strings.TrimPrefix(modelName, "models/")))

	contents := mapHistoryToGemini(history)

	reqPayload := GeminiRequest{
		Contents: contents,
	}

	if systemInstruction != "" {
		reqPayload.SystemInstruction = &GeminiInstruction{
			Parts: []GeminiPart{{Text: systemInstruction}},
		}
	}

	if len(tools) > 0 {
		reqPayload.Tools = MapToolsToGemini(tools)
		// Bound the thinking budget for thinking models during tool invocation loops
		if strings.Contains(modelName, "gemini-3.") || strings.Contains(modelName, "gemini-2.5") {
			budget := 1024
			reqPayload.GenerationConfig = &GeminiGenerationConfig{
				ThinkingConfig: &GeminiThinkingConfig{
					ThinkingBudget: &budget,
				},
			}
		}
	}

	reqBytes, err := json.Marshal(reqPayload)
	if err != nil {
		return nil, fmt.Errorf("failed to marshal request payload: %w", err)
	}

	var resp *http.Response
	attempts := p.maxRetries + 1
	if attempts < 1 {
		attempts = 1
	}

	baseDelay := p.retryBaseDelay
	if baseDelay <= 0 {
		baseDelay = 1 * time.Second
	}

	for attempt := 0; attempt < attempts; attempt++ {
		req, reqErr := http.NewRequestWithContext(ctx, "POST", apiURL, bytes.NewReader(reqBytes))
		if reqErr != nil {
			return nil, fmt.Errorf("failed to create http request: %w", reqErr)
		}
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("x-goog-api-key", provider.APIKey)

		r, doErr := p.httpClient.Do(req)
		if doErr != nil {
			if ctx.Err() != nil {
				return nil, ctx.Err()
			}
			if attempt < attempts-1 {
				backoff := calculateBackoff(baseDelay, attempt)
				slog.Warn("gemini API network error, retrying with backoff...",
					"err", doErr,
					"attempt", attempt+1,
					"backoff_ms", backoff.Milliseconds(),
				)
				select {
				case <-ctx.Done():
					return nil, ctx.Err()
				case <-time.After(backoff):
					continue
				}
			}
			return nil, fmt.Errorf("http request failed: %w", doErr)
		}

		if isTransientStatus(r.StatusCode) && attempt < attempts-1 {
			body, _ := io.ReadAll(r.Body)
			r.Body.Close()
			backoff := calculateBackoff(baseDelay, attempt)
			slog.Warn("gemini API returned transient error, retrying with backoff...",
				"status", r.StatusCode,
				"error", strings.TrimSpace(string(body)),
				"attempt", attempt+1,
				"backoff_ms", backoff.Milliseconds(),
			)
			select {
			case <-ctx.Done():
				return nil, ctx.Err()
			case <-time.After(backoff):
				continue
			}
		}

		resp = r
		break
	}

	respBody := NewInactivityReader(resp.Body, p.inactivityTimeout)
	defer respBody.Close()

	if resp.StatusCode != http.StatusOK {
		body, _ := io.ReadAll(respBody)
		err := fmt.Errorf("gemini API returned status %d: %s", resp.StatusCode, string(body))
		if resp.StatusCode == http.StatusServiceUnavailable || resp.StatusCode == http.StatusTooManyRequests {
			// Overloaded or rate limited: another model may be able to serve the request.
			return nil, fmt.Errorf("%w: %w", usecase.ErrModelUnavailable, err)
		}
		return nil, err
	}

	scanner := bufio.NewScanner(respBody)
	buf := make([]byte, 64*1024)
	scanner.Buffer(buf, 1024*1024)

	var accumulatedText strings.Builder
	var toolCall *struct {
		Name             string
		Args             json.RawMessage
		ThoughtSignature string
	}
	var lastThoughtSignature string
	var usage usecase.LLMUsage
	var hasContent bool

	for scanner.Scan() {
		line := strings.TrimSpace(scanner.Text())
		if !strings.HasPrefix(line, "data:") {
			if strings.HasPrefix(line, "{") || strings.HasPrefix(line, "[") {
				line = "data: " + line
			} else {
				continue
			}
		}

		dataStr := strings.TrimSpace(strings.TrimPrefix(line, "data:"))
		if dataStr == "" || dataStr == "[DONE]" {
			continue
		}

		var geminiResponses []GeminiResponse
		if strings.HasPrefix(dataStr, "[") {
			_ = json.Unmarshal([]byte(dataStr), &geminiResponses)
		} else {
			var single GeminiResponse
			if err := json.Unmarshal([]byte(dataStr), &single); err == nil {
				geminiResponses = []GeminiResponse{single}
			}
		}

		for _, geminiResp := range geminiResponses {
			if geminiResp.UsageMetadata != nil {
				usage.PromptTokens = geminiResp.UsageMetadata.PromptTokenCount
				usage.CompletionTokens = geminiResp.UsageMetadata.CandidatesTokenCount
				usage.TotalTokens = geminiResp.UsageMetadata.TotalTokenCount
			}

			if len(geminiResp.Candidates) > 0 && len(geminiResp.Candidates[0].Content.Parts) > 0 {
				for _, part := range geminiResp.Candidates[0].Content.Parts {
					var sig string
					if part.FunctionCall != nil {
						if part.FunctionCall.ThoughtSignature != "" {
							sig = part.FunctionCall.ThoughtSignature
						} else if part.FunctionCall.ThoughtSignatureCamel != "" {
							sig = part.FunctionCall.ThoughtSignatureCamel
						}
					}
					if sig == "" {
						if part.ThoughtSignature != "" {
							sig = part.ThoughtSignature
						} else if part.ThoughtSignatureCamel != "" {
							sig = part.ThoughtSignatureCamel
						}
					}
					if sig != "" {
						lastThoughtSignature = sig
					}

					if part.FunctionCall != nil {
						if toolCall == nil {
							toolCall = &struct {
								Name             string
								Args             json.RawMessage
								ThoughtSignature string
							}{
								Name:             part.FunctionCall.Name,
								Args:             part.FunctionCall.Args,
								ThoughtSignature: lastThoughtSignature,
							}
						} else {
							if part.FunctionCall.Name != "" {
								toolCall.Name = part.FunctionCall.Name
							}
							if len(part.FunctionCall.Args) > 0 {
								toolCall.Args = part.FunctionCall.Args
							}
							if lastThoughtSignature != "" {
								toolCall.ThoughtSignature = lastThoughtSignature
							}
						}
						hasContent = true
					} else if lastThoughtSignature != "" && toolCall != nil {
						toolCall.ThoughtSignature = lastThoughtSignature
					}

					if part.Text != "" {
						hasContent = true
						accumulatedText.WriteString(part.Text)
						if onToken != nil {
							onToken(part.Text)
						}
					}
				}
			}
		}
	}

	if err := scanner.Err(); err != nil {
		if errors.Is(err, ErrStreamTimeout) {
			return nil, fmt.Errorf("%w: %v", usecase.ErrStreamTimeout, err)
		}
		return nil, fmt.Errorf("error reading gemini stream: %w", err)
	}

	if !hasContent {
		return nil, fmt.Errorf("gemini API returned empty response candidates")
	}

	var decision usecase.LLMDecision
	decision.Usage = usage
	if toolCall != nil {
		decision.Type = usecase.DecisionInvokeTool
		decision.ToolName = toolCall.Name
		decision.ToolArgs = string(toolCall.Args)
		decision.ThoughtSignature = toolCall.ThoughtSignature
	} else {
		decision.Type = usecase.DecisionFinalizeResponse
		decision.Token = accumulatedText.String()
	}

	return &decision, nil
}

func mapHistoryToGemini(history []*domain.Message) []GeminiContent {
	var contents []GeminiContent
	for _, msg := range history {
		if msg.Sender == domain.SenderSystem {
			continue
		}

		var role string
		var part GeminiPart

		switch msg.Sender {
		case domain.SenderUser:
			role = "user"
			part = GeminiPart{Text: msg.Content}
		case domain.SenderAgent:
			role = "model"
			if call, err := domain.ParseToolCallMessage(msg); err == nil {
				part = GeminiPart{
					ThoughtSignature: call.ThoughtSignature,
					FunctionCall: &GeminiFunctionCall{
						Name: call.Name,
						Args: call.Args,
					},
				}
			} else {
				part = GeminiPart{Text: msg.Content}
			}
		case domain.SenderTool:
			role = "user"
			toolName := "unknown"
			for i := len(contents) - 1; i >= 0; i-- {
				if contents[i].Role == "model" {
					for _, p := range contents[i].Parts {
						if p.FunctionCall != nil {
							toolName = p.FunctionCall.Name
							break
						}
					}
					if toolName != "unknown" {
						break
					}
				}
			}

			var respMap map[string]any
			var raw any
			if err := json.Unmarshal([]byte(msg.Content), &raw); err == nil {
				if m, ok := raw.(map[string]any); ok {
					respMap = m
				} else {
					respMap = map[string]any{"content": raw}
				}
			} else {
				respMap = map[string]any{"content": msg.Content}
			}

			part = GeminiPart{
				FunctionResponse: &GeminiFunctionResponse{
					Name:     toolName,
					Response: respMap,
				},
			}
		}

		contents = append(contents, GeminiContent{
			Role:  role,
			Parts: []GeminiPart{part},
		})
	}
	return contents
}
