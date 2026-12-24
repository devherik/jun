// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc_test

import (
	"context"
	"testing"
	"time"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/infrastructure/rpc"
	"github.com/devherik/jun-harness/infrastructure/rpc/pb"
)

type mockTelemetryRepoForHandler struct {
	llmCalls  []*domain.LLMCallTelemetry
	toolCalls []*domain.ToolCallTelemetry
}

func (m *mockTelemetryRepoForHandler) LogLLMCall(ctx context.Context, log *domain.LLMCallTelemetry) error {
	return nil
}

func (m *mockTelemetryRepoForHandler) LogToolCall(ctx context.Context, log *domain.ToolCallTelemetry) error {
	return nil
}

func (m *mockTelemetryRepoForHandler) GetLLMCalls(ctx context.Context, sessionID string) ([]*domain.LLMCallTelemetry, error) {
	return m.llmCalls, nil
}

func (m *mockTelemetryRepoForHandler) GetToolCalls(ctx context.Context, sessionID string) ([]*domain.ToolCallTelemetry, error) {
	return m.toolCalls, nil
}

func (m *mockTelemetryRepoForHandler) GetToolCallsByLLMCall(ctx context.Context, llmCallID string) ([]*domain.ToolCallTelemetry, error) {
	return nil, nil
}

func TestTelemetryHandler_IsolatedUnitTests(t *testing.T) {
	repo := &mockTelemetryRepoForHandler{
		llmCalls: []*domain.LLMCallTelemetry{
			{
				ID:               "call-1",
				SessionID:        "session-1",
				Model:            "gemini-2.5",
				PromptTokens:     10,
				CompletionTokens: 20,
				TotalTokens:      30,
				DurationMs:       150,
				CreatedAt:        time.Now(),
			},
		},
		toolCalls: []*domain.ToolCallTelemetry{
			{
				ID:         "tool-1",
				SessionID:  "session-1",
				ToolName:   "search",
				Arguments:  `{"q":"test"}`,
				Status:     domain.StatusSuccess,
				DurationMs: 50,
				CreatedAt:  time.Now(),
			},
		},
	}

	handler := rpc.NewTelemetryHandler(repo)
	ctx := context.Background()

	// 1. GetLLMCalls
	llmResp, err := handler.GetLLMCalls(ctx, &pb.GetLLMCallsRequest{SessionId: "session-1"})
	if err != nil {
		t.Fatalf("GetLLMCalls failed: %v", err)
	}
	if len(llmResp.Calls) != 1 || llmResp.Calls[0].Model != "gemini-2.5" {
		t.Errorf("unexpected LLM calls response: %+v", llmResp.Calls)
	}

	// 2. GetToolCalls
	toolResp, err := handler.GetToolCalls(ctx, &pb.GetToolCallsRequest{SessionId: "session-1"})
	if err != nil {
		t.Fatalf("GetToolCalls failed: %v", err)
	}
	if len(toolResp.Calls) != 1 || toolResp.Calls[0].ToolName != "search" {
		t.Errorf("unexpected Tool calls response: %+v", toolResp.Calls)
	}
}
