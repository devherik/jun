// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package llm_test

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
	"github.com/devherik/jun-harness/infrastructure/llm"
)

func TestMapSchemaToGemini(t *testing.T) {
	rawSchema := `{
		"type": "object",
		"properties": {
			"filepath": {
				"type": "string",
				"description": "Path to file"
			},
			"lines": {
				"type": "integer"
			}
		},
		"required": ["filepath"]
	}`

	schema, err := llm.MapSchemaToGemini(rawSchema)
	if err != nil {
		t.Fatalf("failed to map schema: %v", err)
	}

	if schema.Type != "OBJECT" {
		t.Errorf("expected type OBJECT, got %q", schema.Type)
	}

	propFile, ok := schema.Properties["filepath"]
	if !ok {
		t.Fatal("missing property filepath")
	}
	if propFile.Type != "STRING" || propFile.Description != "Path to file" {
		t.Errorf("unexpected filepath property schema: %+v", propFile)
	}

	propLines, ok := schema.Properties["lines"]
	if !ok {
		t.Fatal("missing property lines")
	}
	if propLines.Type != "INTEGER" {
		t.Errorf("expected type INTEGER, got %q", propLines.Type)
	}

	if len(schema.Required) != 1 || schema.Required[0] != "filepath" {
		t.Errorf("unexpected required fields: %v", schema.Required)
	}
}

func TestLLMClient_Generate_SuccessText(t *testing.T) {
	// Setup mock API response for Gemini text content
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		resp := map[string]any{
			"candidates": []map[string]any{
				{
					"content": map[string]any{
						"parts": []map[string]any{
							{
								"text": "Hello user, how can I help you?",
							},
						},
					},
				},
			},
			"usageMetadata": map[string]any{
				"promptTokenCount":     10,
				"candidatesTokenCount": 8,
				"totalTokenCount":      18,
			},
		}
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		_ = json.NewEncoder(w).Encode(resp)
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   "test-api-key",
		BaseURL:  server.URL,
		IsActive: true,
	}

	client := llm.NewClient()
	ctx := context.Background()

	var streamedTokens []string
	dec, err := client.Generate(ctx, provider, "gemini-2.0-flash", "System instruction", nil, nil, func(token string) {
		streamedTokens = append(streamedTokens, token)
	})
	if err != nil {
		t.Fatalf("expected Generate to succeed, got: %v", err)
	}

	if dec.Type != usecase.DecisionFinalizeResponse {
		t.Errorf("expected DecisionFinalizeResponse, got %v", dec.Type)
	}
	if dec.Token != "Hello user, how can I help you?" {
		t.Errorf("expected response token, got %q", dec.Token)
	}
	if len(streamedTokens) != 1 || streamedTokens[0] != "Hello user, how can I help you?" {
		t.Errorf("expected streamed token callback to be invoked, got: %v", streamedTokens)
	}
	if dec.Usage.TotalTokens != 18 {
		t.Errorf("expected 18 total tokens, got %d", dec.Usage.TotalTokens)
	}
}

func TestLLMClient_Generate_SSEStream(t *testing.T) {
	// Setup mock SSE streaming response for Gemini
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "text/event-stream")
		w.WriteHeader(http.StatusOK)

		chunks := []string{
			`data: {"candidates": [{"content": {"parts": [{"text": "Hello"}]}}]}`,
			`data: {"candidates": [{"content": {"parts": [{"text": " world"}]}}], "usageMetadata": {"promptTokenCount": 5, "candidatesTokenCount": 2, "totalTokenCount": 7}}`,
		}

		for _, chunk := range chunks {
			_, _ = fmt.Fprintf(w, "%s\n\n", chunk)
		}
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   "test-api-key",
		BaseURL:  server.URL,
		IsActive: true,
	}

	client := llm.NewClient()
	ctx := context.Background()

	var tokens []string
	dec, err := client.Generate(ctx, provider, "gemini-2.0-flash", "System instruction", nil, nil, func(token string) {
		tokens = append(tokens, token)
	})
	if err != nil {
		t.Fatalf("expected Generate SSE to succeed, got: %v", err)
	}

	if dec.Token != "Hello world" {
		t.Errorf("expected accumulated 'Hello world', got %q", dec.Token)
	}
	if strings.Join(tokens, "") != "Hello world" {
		t.Errorf("expected incremental tokens matching 'Hello world', got: %v", tokens)
	}
	if len(tokens) != 2 {
		t.Errorf("expected 2 token chunks, got %d", len(tokens))
	}
	if dec.Usage.TotalTokens != 7 {
		t.Errorf("expected 7 tokens usage, got %d", dec.Usage.TotalTokens)
	}
}

func TestLLMClient_Generate_ToolCall(t *testing.T) {
	// Setup mock API response for Gemini function call
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		resp := map[string]any{
			"candidates": []map[string]any{
				{
					"content": map[string]any{
						"parts": []map[string]any{
							{
								"functionCall": map[string]any{
									"name": "view_file",
									"args": map[string]any{
										"path": "GEMINI.md",
									},
								},
							},
						},
					},
				},
			},
			"usageMetadata": map[string]any{
				"promptTokenCount":     15,
				"candidatesTokenCount": 12,
				"totalTokenCount":      27,
			},
		}
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		_ = json.NewEncoder(w).Encode(resp)
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   "test-api-key",
		BaseURL:  server.URL,
		IsActive: true,
	}

	client := llm.NewClient()
	ctx := context.Background()

	tools := []domain.ToolDefinition{
		{
			Name:        "view_file",
			Description: "View file contents",
			InputSchema: `{"type":"object","properties":{"path":{"type":"string"}}}`,
		},
	}

	dec, err := client.Generate(ctx, provider, "gemini-2.0-flash", "Instructions", nil, tools, nil)

	if err != nil {
		t.Fatalf("expected Generate to succeed, got: %v", err)
	}

	if dec.Type != usecase.DecisionInvokeTool {
		t.Errorf("expected DecisionInvokeTool, got %v", dec.Type)
	}
	if dec.ToolName != "view_file" {
		t.Errorf("expected tool_name 'view_file', got %q", dec.ToolName)
	}
	var args map[string]any
	if err := json.Unmarshal([]byte(dec.ToolArgs), &args); err != nil {
		t.Fatalf("failed to unmarshal tool args: %v", err)
	}
	if args["path"] != "GEMINI.md" {
		t.Errorf("expected path parameter 'GEMINI.md', got %v", args["path"])
	}
	if dec.Usage.PromptTokens != 15 {
		t.Errorf("expected 15 prompt tokens, got %d", dec.Usage.PromptTokens)
	}
}

func TestLLMClient_Generate_GeminiToolResponseHistory_ListAndObjectPayloads(t *testing.T) {
	var capturedBody []byte
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		body, err := io.ReadAll(r.Body)
		if err != nil {
			http.Error(w, err.Error(), http.StatusInternalServerError)
			return
		}
		capturedBody = body

		// Simulate Gemini REST API Protobuf validation:
		// "response" inside functionResponse must be a JSON object (google.protobuf.Struct),
		// NOT a JSON list or primitive value.
		var rawPayload map[string]any
		if err := json.Unmarshal(body, &rawPayload); err != nil {
			http.Error(w, "invalid json", http.StatusBadRequest)
			return
		}

		contents, ok := rawPayload["contents"].([]any)
		if !ok {
			http.Error(w, "missing contents", http.StatusBadRequest)
			return
		}

		for _, c := range contents {
			cMap, ok := c.(map[string]any)
			if !ok {
				continue
			}
			role, _ := cMap["role"].(string)
			if role == "function" {
				w.Header().Set("Content-Type", "application/json")
				w.WriteHeader(http.StatusBadRequest)
				_, _ = w.Write([]byte(`{
					"error": {
						"code": 400,
						"message": "Role 'function' is not supported. Please use a valid role: SYSTEM, SYSTEM_1, USER, ASSISTANT, DEVELOPER, CONTEXT, USER_CONTEXT, MODEL, USER.",
						"status": "INVALID_ARGUMENT"
					}
				}`))
				return
			}
			parts, ok := cMap["parts"].([]any)
			if !ok {
				continue
			}
			for _, p := range parts {
				pMap, ok := p.(map[string]any)
				if !ok {
					continue
				}
				if fnResp, ok := pMap["functionResponse"].(map[string]any); ok {
					respField := fnResp["response"]
					if _, isMap := respField.(map[string]any); !isMap {
						w.Header().Set("Content-Type", "application/json")
						w.WriteHeader(http.StatusBadRequest)
						_, _ = w.Write([]byte(`{
							"error": {
								"code": 400,
								"message": "Invalid JSON payload received. Unknown name \"response\" at 'contents.parts.function_response': Proto field is not repeating, cannot start list.",
								"status": "INVALID_ARGUMENT"
							}
						}`))
						return
					}
				}
			}
		}

		resp := map[string]any{
			"candidates": []map[string]any{
				{
					"content": map[string]any{
						"parts": []map[string]any{
							{
								"text": "Based on the retrieved documents, here is the answer.",
							},
						},
					},
				},
			},
		}
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		_ = json.NewEncoder(w).Encode(resp)
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   "test-key",
		BaseURL:  server.URL,
		IsActive: true,
	}

	client := llm.NewClient()
	ctx := context.Background()

	testCases := []struct {
		name        string
		toolContent string
	}{
		{
			name:        "JSON Array (e.g. RAG chunks / MCP lists)",
			toolContent: `[{"id":1,"document_name":"GEMINI.md","content":"Clean Architecture"},{"id":2,"document_name":"SPEC.md","content":"Microservices"}]`,
		},
		{
			name:        "JSON Object",
			toolContent: `{"status":"success","count":2,"items":["doc1","doc2"]}`,
		},
		{
			name:        "Plain Text",
			toolContent: "File contents: hello world",
		},
		{
			name:        "Quoted JSON string",
			toolContent: `"plain string result"`,
		},
		{
			name:        "Empty String",
			toolContent: "",
		},
	}

	for _, tc := range testCases {
		t.Run(tc.name, func(t *testing.T) {
			history := []*domain.Message{
				{Sender: domain.SenderUser, Content: "Find information about architecture"},
				{Sender: domain.SenderAgent, Content: `tool_call:{"name":"rag_search","args":{"query":"architecture"}}`},
				{Sender: domain.SenderTool, Content: tc.toolContent},
			}

			dec, err := client.Generate(ctx, provider, "gemini-2.0-flash", "", history, nil, nil)
			if err != nil {
				t.Fatalf("expected Generate to succeed for %s, got error: %v (captured body: %s)", tc.name, err, string(capturedBody))
			}

			if dec.Type != usecase.DecisionFinalizeResponse {
				t.Errorf("expected DecisionFinalizeResponse, got %v", dec.Type)
			}
			if dec.Token != "Based on the retrieved documents, here is the answer." {
				t.Errorf("unexpected token response: %q", dec.Token)
			}
		})
	}
}

func TestOllamaProvider_Generate_SuccessText(t *testing.T) {
	// Setup mock API response for Ollama chat stream
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/api/chat" {
			http.NotFound(w, r)
			return
		}
		var req map[string]any
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
			http.Error(w, err.Error(), http.StatusBadRequest)
			return
		}
		if req["model"] != "llama3.1" {
			http.Error(w, "unexpected model", http.StatusBadRequest)
			return
		}

		w.Header().Set("Content-Type", "application/x-ndjson")
		w.WriteHeader(http.StatusOK)

		chunks := []string{
			`{"message": {"role": "assistant", "content": "Hello "}, "done": false}`,
			`{"message": {"role": "assistant", "content": "from Ollama!"}, "done": true, "prompt_eval_count": 8, "eval_count": 6}`,
		}
		for _, chunk := range chunks {
			_, _ = fmt.Fprintln(w, chunk)
		}
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderOllama,
		BaseURL:  server.URL,
		IsActive: true,
	}

	client := llm.NewClient()
	ctx := context.Background()

	var streamedTokens []string
	history := []*domain.Message{
		{Sender: domain.SenderUser, Content: "Hi"},
	}

	dec, err := client.Generate(ctx, provider, "", "System instruction", history, nil, func(token string) {
		streamedTokens = append(streamedTokens, token)
	})
	if err != nil {
		t.Fatalf("expected Ollama Generate to succeed, got: %v", err)
	}

	if dec.Type != usecase.DecisionFinalizeResponse {
		t.Errorf("expected DecisionFinalizeResponse, got %v", dec.Type)
	}
	if dec.Token != "Hello from Ollama!" {
		t.Errorf("expected 'Hello from Ollama!', got %q", dec.Token)
	}
	if strings.Join(streamedTokens, "") != "Hello from Ollama!" {
		t.Errorf("expected streamed tokens to assemble to 'Hello from Ollama!', got: %v", streamedTokens)
	}
	if dec.Usage.PromptTokens != 8 || dec.Usage.CompletionTokens != 6 || dec.Usage.TotalTokens != 14 {
		t.Errorf("unexpected usage counts: %+v", dec.Usage)
	}
}

func TestOllamaProvider_Generate_EmptyResponse(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = fmt.Fprintln(w, `{"message": {"role": "assistant", "content": ""}, "done": true}`)
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderOllama,
		BaseURL:  server.URL,
		IsActive: true,
	}

	client := llm.NewClient()
	ctx := context.Background()

	_, err := client.Generate(ctx, provider, "llama3.1", "", nil, nil, nil)
	if err == nil {
		t.Fatal("expected error on empty response, got nil")
	}
	if !strings.Contains(err.Error(), "empty response") {
		t.Errorf("expected empty response error, got: %v", err)
	}
}

func TestOllamaProvider_Generate_HttpError(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusInternalServerError)
		_, _ = fmt.Fprintln(w, "internal server failure")
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderOllama,
		BaseURL:  server.URL,
		IsActive: true,
	}

	client := llm.NewClient()
	ctx := context.Background()

	_, err := client.Generate(ctx, provider, "llama3.1", "", nil, nil, nil)
	if err == nil {
		t.Fatal("expected error on HTTP 500, got nil")
	}
	if !strings.Contains(err.Error(), "status 500") {
		t.Errorf("expected status 500 in error, got: %v", err)
	}
}

func TestClient_UnsupportedProvider(t *testing.T) {
	client := llm.NewClient()
	ctx := context.Background()

	provider := &domain.LLMProviderConfig{
		Provider: domain.LLMProvider("UNSUPPORTED_XYZ"),
		IsActive: true,
	}

	_, err := client.Generate(ctx, provider, "model", "", nil, nil, nil)
	if err == nil {
		t.Fatal("expected error for unsupported provider, got nil")
	}
	if !strings.Contains(err.Error(), "unsupported provider") {
		t.Errorf("expected 'unsupported provider' error, got: %v", err)
	}
}

type mockCustomProvider struct {
	invoked bool
}

func (m *mockCustomProvider) Generate(
	ctx context.Context,
	provider *domain.LLMProviderConfig,
	modelName string,
	systemInstruction string,
	history []*domain.Message,
	tools []domain.ToolDefinition,
	onToken usecase.TokenStreamFunc,
) (*usecase.LLMDecision, error) {
	m.invoked = true
	return &usecase.LLMDecision{
		Type:  usecase.DecisionFinalizeResponse,
		Token: "custom response",
	}, nil
}

func TestClient_RegisterProvider(t *testing.T) {
	client := llm.NewClient()
	customProv := &mockCustomProvider{}
	client.RegisterProvider("CUSTOM_AI", customProv)

	ctx := context.Background()
	provider := &domain.LLMProviderConfig{
		Provider: domain.LLMProvider("CUSTOM_AI"),
		IsActive: true,
	}

	dec, err := client.Generate(ctx, provider, "custom-model", "", nil, nil, nil)
	if err != nil {
		t.Fatalf("expected registered custom provider to succeed, got: %v", err)
	}
	if !customProv.invoked {
		t.Error("expected custom provider to be invoked")
	}
	if dec.Token != "custom response" {
		t.Errorf("expected 'custom response', got %q", dec.Token)
	}

	p, ok := client.Provider("CUSTOM_AI")
	if !ok || p == nil {
		t.Error("expected Provider method to return registered provider")
	}
}

func TestLLMClient_Generate_GeminiThoughtSignaturePreservation(t *testing.T) {
	const expectedSig = "crypto-thought-sig-12345"
	var turn int
	var capturedPayload map[string]any

	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		turn++
		body, _ := io.ReadAll(r.Body)

		if turn == 1 {
			// First turn: model responds with thought_signature on Part and functionCall
			resp := map[string]any{
				"candidates": []map[string]any{
					{
						"content": map[string]any{
							"parts": []map[string]any{
								{
									"thought_signature": expectedSig,
									"functionCall": map[string]any{
										"name": "rag_search",
										"args": map[string]any{
											"query": "Olive Labs",
										},
									},
								},
							},
						},
					},
				},
			}
			w.Header().Set("Content-Type", "application/json")
			w.WriteHeader(http.StatusOK)
			_ = json.NewEncoder(w).Encode(resp)
			return
		}

		// Second turn: client submits tool result.
		// Server asserts thought_signature is on Part (contents[1].parts[0].thought_signature),
		// and NOT inside function_call (which causes 400 Unknown name thought_signature).
		_ = json.Unmarshal(body, &capturedPayload)
		contents, _ := capturedPayload["contents"].([]any)
		var foundSignature string
		for _, c := range contents {
			cMap, _ := c.(map[string]any)
			parts, _ := cMap["parts"].([]any)
			for _, p := range parts {
				pMap, _ := p.(map[string]any)
				if fnCall, ok := pMap["functionCall"].(map[string]any); ok {
					if _, hasInsideFn := fnCall["thought_signature"]; hasInsideFn {
						w.Header().Set("Content-Type", "application/json")
						w.WriteHeader(http.StatusBadRequest)
						_, _ = w.Write([]byte(`{
							"error": {
								"code": 400,
								"message": "Invalid JSON payload received. Unknown name \"thought_signature\" at 'contents[1].parts[0].function_call': Cannot find field.",
								"status": "INVALID_ARGUMENT"
							}
						}`))
						return
					}
					if sig, ok := pMap["thought_signature"].(string); ok {
						foundSignature = sig
					}
				}
			}
		}

		if foundSignature != expectedSig {
			w.Header().Set("Content-Type", "application/json")
			w.WriteHeader(http.StatusBadRequest)
			_, _ = w.Write([]byte(`{
				"error": {
					"code": 400,
					"message": "Function call is missing a thought_signature in functionCall parts.",
					"status": "INVALID_ARGUMENT"
				}
			}`))
			return
		}

		// Return final response
		resp := map[string]any{
			"candidates": []map[string]any{
				{
					"content": map[string]any{
						"parts": []map[string]any{
							{
								"text": "Olive Labs is a digital studio.",
							},
						},
					},
				},
			},
		}
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		_ = json.NewEncoder(w).Encode(resp)
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   "test-key",
		BaseURL:  server.URL,
		IsActive: true,
	}

	client := llm.NewClient()
	ctx := context.Background()

	// Turn 1: User asks question, model emits functionCall with thought_signature
	dec1, err := client.Generate(ctx, provider, "gemini-3.8-flash", "", []*domain.Message{
		{Sender: domain.SenderUser, Content: "What is Olive Labs?"},
	}, nil, nil)
	if err != nil {
		t.Fatalf("turn 1 failed: %v", err)
	}

	if dec1.Type != usecase.DecisionInvokeTool {
		t.Fatalf("expected DecisionInvokeTool, got %v", dec1.Type)
	}
	if dec1.ThoughtSignature != expectedSig {
		t.Fatalf("expected ThoughtSignature %q, got %q", expectedSig, dec1.ThoughtSignature)
	}

	// Turn 2: Client echoes back the functionCall with its thought_signature and tool result
	toolCallJSON, _ := json.Marshal(map[string]any{
		"name":              dec1.ToolName,
		"args":              json.RawMessage(dec1.ToolArgs),
		"thought_signature": dec1.ThoughtSignature,
	})

	history := []*domain.Message{
		{Sender: domain.SenderUser, Content: "What is Olive Labs?"},
		{Sender: domain.SenderAgent, Content: fmt.Sprintf("tool_call:%s", string(toolCallJSON))},
		{Sender: domain.SenderTool, Content: `[{"content":"Olive Labs documentation"}]`},
	}

	dec2, err := client.Generate(ctx, provider, "gemini-3.8-flash", "", history, nil, nil)
	if err != nil {
		t.Fatalf("turn 2 failed to preserve thought_signature: %v", err)
	}

	if dec2.Type != usecase.DecisionFinalizeResponse {
		t.Errorf("expected DecisionFinalizeResponse, got %v", dec2.Type)
	}
	if dec2.Token != "Olive Labs is a digital studio." {
		t.Errorf("unexpected token: %q", dec2.Token)
	}
}

func TestGeminiProvider_RetryOn503_Success(t *testing.T) {
	attempts := 0
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		attempts++
		if attempts < 3 {
			w.WriteHeader(http.StatusServiceUnavailable)
			_, _ = w.Write([]byte(`{"error":{"code":503,"message":"high demand"}}`))
			return
		}

		resp := map[string]any{
			"candidates": []map[string]any{
				{
					"content": map[string]any{
						"parts": []map[string]any{
							{"text": "Recovered successfully!"},
						},
					},
				},
			},
		}
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		_ = json.NewEncoder(w).Encode(resp)
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   "test-key",
		BaseURL:  server.URL,
		IsActive: true,
	}

	gemini := llm.NewGeminiProvider(server.Client()).WithRetryConfig(5*time.Millisecond, 3)
	ctx := context.Background()

	decision, err := gemini.Generate(ctx, provider, "gemini-2.0-flash", "", []*domain.Message{
		{Sender: domain.SenderUser, Content: "Hello"},
	}, nil, nil)

	if err != nil {
		t.Fatalf("expected retry to succeed, got error: %v", err)
	}
	if decision.Token != "Recovered successfully!" {
		t.Errorf("unexpected token: %q", decision.Token)
	}
	if attempts != 3 {
		t.Errorf("expected exactly 3 attempts, got %d", attempts)
	}
}

func TestGeminiProvider_RetryOn503_Exhausted(t *testing.T) {
	attempts := 0
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		attempts++
		w.WriteHeader(http.StatusServiceUnavailable)
		_, _ = w.Write([]byte(`{"error":{"code":503,"message":"high demand"}}`))
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   "test-key",
		BaseURL:  server.URL,
		IsActive: true,
	}

	gemini := llm.NewGeminiProvider(server.Client()).WithRetryConfig(5*time.Millisecond, 2)
	ctx := context.Background()

	_, err := gemini.Generate(ctx, provider, "gemini-2.0-flash", "", []*domain.Message{
		{Sender: domain.SenderUser, Content: "Hello"},
	}, nil, nil)

	if err == nil {
		t.Fatal("expected error after retries exhausted, got nil")
	}
	if !strings.Contains(err.Error(), "status 503") {
		t.Errorf("expected error to mention status 503, got: %v", err)
	}
	// Max retries 2 -> total attempts = 3 (1 initial + 2 retries)
	if attempts != 3 {
		t.Errorf("expected 3 total attempts, got %d", attempts)
	}
}

func TestGeminiProvider_APIKeySentInHeaderNotURL(t *testing.T) {
	const apiKey = "super-secret-key"
	var gotPath, gotQuery, gotHeader string
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		gotPath = r.URL.EscapedPath()
		gotQuery = r.URL.RawQuery
		gotHeader = r.Header.Get("x-goog-api-key")
		w.WriteHeader(http.StatusBadRequest)
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   apiKey,
		BaseURL:  server.URL,
		IsActive: true,
	}

	gemini := llm.NewGeminiProvider(server.Client()).WithRetryConfig(time.Millisecond, 0)
	_, _ = gemini.Generate(context.Background(), provider, "models/gemini-2.0-flash", "", []*domain.Message{
		{Sender: domain.SenderUser, Content: "Hello"},
	}, nil, nil)

	if gotHeader != apiKey {
		t.Errorf("expected API key in x-goog-api-key header, got %q", gotHeader)
	}
	if strings.Contains(gotQuery, apiKey) || strings.Contains(gotQuery, "key=") {
		t.Errorf("API key must not be sent in the query string, got %q", gotQuery)
	}
	if gotPath != "/v1beta/models/gemini-2.0-flash:streamGenerateContent" {
		t.Errorf("unexpected request path: %q", gotPath)
	}
}

func TestGeminiProvider_NetworkErrorDoesNotLeakAPIKey(t *testing.T) {
	const apiKey = "super-secret-key"
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {}))
	baseURL := server.URL
	server.Close() // Force a connection error so the *url.Error path is exercised

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   apiKey,
		BaseURL:  baseURL,
		IsActive: true,
	}

	gemini := llm.NewGeminiProvider(nil).WithRetryConfig(time.Millisecond, 0)
	_, err := gemini.Generate(context.Background(), provider, "gemini-2.0-flash", "", []*domain.Message{
		{Sender: domain.SenderUser, Content: "Hello"},
	}, nil, nil)

	if err == nil {
		t.Fatal("expected a network error, got nil")
	}
	if strings.Contains(err.Error(), apiKey) {
		t.Errorf("error must not contain the API key, got: %v", err)
	}
}

func TestGeminiProvider_ThinkingConfig_Payload(t *testing.T) {
	var receivedBody []byte
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		receivedBody, _ = io.ReadAll(r.Body)
		resp := map[string]any{
			"candidates": []map[string]any{
				{
					"content": map[string]any{
						"parts": []map[string]any{
							{"text": "Response with thinking budget"},
						},
					},
				},
			},
		}
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		_ = json.NewEncoder(w).Encode(resp)
	}))
	defer server.Close()

	provider := &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   "test-key",
		BaseURL:  server.URL,
		IsActive: true,
	}

	gemini := llm.NewGeminiProvider(server.Client())
	ctx := context.Background()

	tools := []domain.ToolDefinition{
		{Name: "test_tool", Description: "A test tool", InputSchema: `{"type":"object"}`},
	}

	_, err := gemini.Generate(ctx, provider, "gemini-3.8-flash", "", []*domain.Message{
		{Sender: domain.SenderUser, Content: "Use a tool"},
	}, tools, nil)

	if err != nil {
		t.Fatalf("generate failed: %v", err)
	}

	var reqPayload llm.GeminiRequest
	if err := json.Unmarshal(receivedBody, &reqPayload); err != nil {
		t.Fatalf("failed to unmarshal request body: %v", err)
	}

	if reqPayload.GenerationConfig == nil || reqPayload.GenerationConfig.ThinkingConfig == nil {
		t.Fatal("expected GenerationConfig.ThinkingConfig to be populated")
	}

	if reqPayload.GenerationConfig.ThinkingConfig.ThinkingBudget == nil ||
		*reqPayload.GenerationConfig.ThinkingConfig.ThinkingBudget != 1024 {
		t.Errorf("expected thinkingBudget 1024, got %v", reqPayload.GenerationConfig.ThinkingConfig.ThinkingBudget)
	}
}

func TestGeminiProvider_UnavailabilityIsTyped(t *testing.T) {
	for code, wantUnavailable := range map[int]bool{
		http.StatusServiceUnavailable: true,
		http.StatusTooManyRequests:    true,
		http.StatusBadRequest:         false,
	} {
		server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			w.WriteHeader(code)
			_, _ = w.Write([]byte(`{"error":{"message":"nope"}}`))
		}))
		gemini := llm.NewGeminiProvider(server.Client()).WithRetryConfig(time.Millisecond, 0)
		_, err := gemini.Generate(context.Background(), &domain.LLMProviderConfig{Provider: domain.ProviderGemini, APIKey: "k", BaseURL: server.URL},
			"gemini-2.5-pro", "", []*domain.Message{{Sender: domain.SenderUser, Content: "hi"}}, nil, nil)
		server.Close()

		if got := errors.Is(err, usecase.ErrModelUnavailable); got != wantUnavailable {
			t.Errorf("status %d: errors.Is(err, ErrModelUnavailable) = %v, want %v (err: %v)", code, got, wantUnavailable, err)
		}
	}
}

func TestGeminiProvider_InactivityTimeout(t *testing.T) {
	// Simulate an HTTP server that sends headers, first chunk, then stalls.
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "text/event-stream")
		w.WriteHeader(http.StatusOK)
		flusher, ok := w.(http.Flusher)
		if ok {
			flusher.Flush()
		}
		// Send initial chunk
		_, _ = w.Write([]byte("data: {\"candidates\":[{\"content\":{\"parts\":[{\"text\":\"Hello\"}]}}]}\n\n"))
		if ok {
			flusher.Flush()
		}
		// Stall indefinitely until client disconnects
		<-r.Context().Done()
	}))
	defer server.Close()

	gemini := llm.NewGeminiProvider(server.Client()).
		WithRetryConfig(time.Millisecond, 0).
		WithInactivityTimeout(50 * time.Millisecond)

	var tokens []string
	start := time.Now()
	_, err := gemini.Generate(context.Background(), &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini,
		APIKey:   "fake-key",
		BaseURL:  server.URL,
	}, "gemini-2.0-flash", "", []*domain.Message{
		{Sender: domain.SenderUser, Content: "hi"},
	}, nil, func(token string) {
		tokens = append(tokens, token)
	})

	elapsed := time.Since(start)

	if err == nil {
		t.Fatal("expected inactivity timeout error, got nil")
	}
	if !errors.Is(err, usecase.ErrStreamTimeout) {
		t.Fatalf("expected ErrStreamTimeout, got: %v", err)
	}
	if elapsed > 1*time.Second {
		t.Fatalf("expected timeout within ~50ms, took %v", elapsed)
	}
	if len(tokens) != 1 || tokens[0] != "Hello" {
		t.Fatalf("expected 1 token 'Hello' before timeout, got: %v", tokens)
	}
}

func TestOllamaProvider_InactivityTimeout(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/x-ndjson")
		w.WriteHeader(http.StatusOK)
		flusher, ok := w.(http.Flusher)
		if ok {
			flusher.Flush()
		}
		// Send initial chunk
		_, _ = w.Write([]byte("{\"message\":{\"role\":\"assistant\",\"content\":\"Hello\"},\"done\":false}\n"))
		if ok {
			flusher.Flush()
		}
		// Stall indefinitely
		<-r.Context().Done()
	}))
	defer server.Close()

	ollama := llm.NewOllamaProvider(server.Client()).
		WithInactivityTimeout(50 * time.Millisecond)

	var tokens []string
	start := time.Now()
	_, err := ollama.Generate(context.Background(), &domain.LLMProviderConfig{
		Provider: domain.ProviderOllama,
		BaseURL:  server.URL,
	}, "llama3.1", "", []*domain.Message{
		{Sender: domain.SenderUser, Content: "hi"},
	}, nil, func(token string) {
		tokens = append(tokens, token)
	})

	elapsed := time.Since(start)

	if err == nil {
		t.Fatal("expected inactivity timeout error, got nil")
	}
	if !errors.Is(err, usecase.ErrStreamTimeout) {
		t.Fatalf("expected ErrStreamTimeout, got: %v", err)
	}
	if elapsed > 1*time.Second {
		t.Fatalf("expected timeout within ~50ms, took %v", elapsed)
	}
	if len(tokens) != 1 || tokens[0] != "Hello" {
		t.Fatalf("expected 1 token 'Hello' before timeout, got: %v", tokens)
	}
}
