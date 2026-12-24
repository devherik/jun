// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
)

type generateCall struct{ model string }

// fallbackFixture runs a workflow whose first Generate call fails with firstErr after emitting
// tokensBeforeError, and whose later calls answer "fallback answer".
func runFallbackWorkflow(t *testing.T, firstErr error, tokensBeforeError ...string) ([]generateCall, *MockWorkflowEventStream, error) {
	t.Helper()
	var calls []generateCall
	llm := &MockLLMClient{GenerateFunc: func(ctx context.Context, p *domain.LLMProviderConfig, model, sys string, h []*domain.Message, tools []domain.ToolDefinition, onToken usecase.TokenStreamFunc) (*usecase.LLMDecision, error) {
		calls = append(calls, generateCall{model: model})
		if len(calls) == 1 {
			for _, tok := range tokensBeforeError {
				onToken(tok)
			}
			return nil, firstErr
		}
		onToken("fallback answer")
		return &usecase.LLMDecision{Type: usecase.DecisionFinalizeResponse, Token: "fallback answer"}, nil
	}}
	sessions := NewMockSessionRepository()
	_ = sessions.CreateSession(context.Background(), &domain.ChatSession{ID: "s", Title: "t"})
	providers := NewMockLLMProviderRepository()
	_ = providers.SaveProvider(context.Background(), &domain.LLMProviderConfig{ID: "p", Provider: domain.ProviderGemini, IsActive: true})
	stream := &MockWorkflowEventStream{}

	uc := mustNewWorkflow(t, usecase.WorkflowDeps{
		Sessions:    sessions,
		Providers:   providers,
		Telemetry:   NewMockTelemetryRepository(),
		LLM:         llm,
		MCPExecutor: NewMockMCPServerExecutor(),
	})
	err := uc.Execute(context.Background(), usecase.ExecuteWorkflowRequest{
		SessionID: "s", Agent: &domain.Agent{ID: "a"}, UserPrompt: "hi", ModelOverride: "gemini-2.5-pro", Stream: stream,
	})
	return calls, stream, err
}

func TestModelFallback_OnlyForTypedUnavailability(t *testing.T) {
	// Any error text containing "503" or "429" used to trigger the fallback.
	calls, _, err := runFallbackWorkflow(t, errors.New("invalid JSON at offset 503 in response"))
	if err == nil {
		t.Fatal("expected the error to be returned")
	}
	if len(calls) != 1 {
		t.Errorf("an unrelated error must not trigger a fallback, got calls %v", calls)
	}
}

func TestModelFallback_WhenTheModelIsUnavailableBeforeAnyToken(t *testing.T) {
	calls, stream, err := runFallbackWorkflow(t, fmt.Errorf("%w: status 503", usecase.ErrModelUnavailable))
	if err != nil {
		t.Fatalf("expected the fallback to answer, got %v", err)
	}
	if len(calls) != 2 || calls[1].model != "gemini-2.0-flash" {
		t.Fatalf("expected a retry on the fallback model, got %v", calls)
	}
	if stream.FinalResponse != "fallback answer" {
		t.Errorf("unexpected final response %q", stream.FinalResponse)
	}
}

func TestModelFallback_NotAfterPartialTokensWereStreamed(t *testing.T) {
	// The client already rendered these tokens and the protocol cannot retract them: falling back
	// would append a second, unrelated answer after the partial one.
	calls, stream, err := runFallbackWorkflow(t, fmt.Errorf("%w: stream cut", usecase.ErrModelUnavailable), "The answer is ")
	if err == nil {
		t.Fatal("expected the error to be returned instead of a mixed response")
	}
	if len(calls) != 1 {
		t.Errorf("expected no fallback after partial output, got calls %v", calls)
	}
	if strings.Contains(strings.Join(stream.Tokens, ""), "fallback answer") {
		t.Errorf("fallback output was appended to the partial answer: %q", strings.Join(stream.Tokens, ""))
	}
}
