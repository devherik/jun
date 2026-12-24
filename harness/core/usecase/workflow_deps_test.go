// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
)

func TestNewExecuteAgentWorkflowUseCase_RequiresCoreDependencies(t *testing.T) {
	full := func() usecase.WorkflowDeps {
		return usecase.WorkflowDeps{
			Sessions:  NewMockSessionRepository(),
			Providers: NewMockLLMProviderRepository(),
			Telemetry: NewMockTelemetryRepository(),
			LLM:       &MockLLMClient{},
		}
	}
	if _, err := usecase.NewExecuteAgentWorkflowUseCase(full()); err != nil {
		t.Fatalf("required dependencies only: %v", err)
	}

	for name, unset := range map[string]func(*usecase.WorkflowDeps){
		"Sessions":  func(d *usecase.WorkflowDeps) { d.Sessions = nil },
		"Providers": func(d *usecase.WorkflowDeps) { d.Providers = nil },
		"Telemetry": func(d *usecase.WorkflowDeps) { d.Telemetry = nil },
		"LLM":       func(d *usecase.WorkflowDeps) { d.LLM = nil },
	} {
		deps := full()
		unset(&deps)
		if _, err := usecase.NewExecuteAgentWorkflowUseCase(deps); !errors.Is(err, usecase.ErrMissingDependency) {
			t.Errorf("without %s: expected ErrMissingDependency, got %v", name, err)
		}
	}
}

// Without an MCP executor a call routed to MCP fails as a tool result; it used to call a method
// on a nil interface and panic.
func TestWorkflow_MCPCallWithoutExecutorFails(t *testing.T) {
	ctx := context.Background()
	sessionRepo := NewMockSessionRepository()
	providerRepo := NewMockLLMProviderRepository()
	_ = providerRepo.SaveProvider(ctx, &domain.LLMProviderConfig{ID: "prov-1", Provider: domain.ProviderGemini, IsActive: true})
	_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "s", Title: "t"})

	uc := newTestWorkflow(t, testWorkflowDeps{
		sessions: sessionRepo, providers: providerRepo, telemetry: NewMockTelemetryRepository(),
		llm: &MockLLMClient{Decisions: []*usecase.LLMDecision{
			{Type: usecase.DecisionInvokeTool, ToolName: "github_search", ToolArgs: `{}`},
			{Type: usecase.DecisionFinalizeResponse, Token: "done"},
		}},
		approvals: &MockToolApprovalRepository{}, gate: &MockToolApprovalGate{Approved: true},
	})
	err := uc.Execute(ctx, usecase.ExecuteWorkflowRequest{
		SessionID: "s", UserPrompt: "search", Stream: &MockWorkflowEventStream{},
		Agent:         &domain.Agent{ID: "a", Name: "Assistant"},
		ContextPolicy: &usecase.ContextPolicy{MinToolPacingDurationMs: -1},
	})
	if err != nil {
		t.Fatalf("Execute: %v", err)
	}
	msgs, _ := sessionRepo.GetSessionMessages(ctx, "s")
	var toolResult string
	for _, m := range msgs {
		if m.Sender == domain.SenderTool {
			toolResult = m.Content
		}
	}
	if toolResult != usecase.ErrNoMCPExecutor.Error() {
		t.Errorf("TOOL message = %q, want %q", toolResult, usecase.ErrNoMCPExecutor.Error())
	}
}
