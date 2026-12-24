// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

func TestExecuteAgentWorkflow_SecuritySettingsReadFailureLocksDownNativeTools(t *testing.T) {
	ctx := context.Background()
	sessionRepo := NewMockSessionRepository()
	providerRepo := NewMockLLMProviderRepository()
	_ = providerRepo.SaveProvider(ctx, &domain.LLMProviderConfig{ID: "prov-1", Provider: domain.ProviderGemini, IsActive: true})
	_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "session-sec", Title: "Security"})

	// The user disabled the terminal, but the stored policy cannot be read this turn.
	securityRepo := NewMockSecurityRepository()
	securityRepo.Settings.AllowTerminalTool = false
	securityRepo.ErrToReturn = errors.New("database is locked")

	var ranCommands []string
	standardTools := &MockStandardToolExecutor{
		RunCommandFn: func(ctx context.Context, command, cwd string, settings *domain.SecuritySettings) (string, error) {
			ranCommands = append(ranCommands, command)
			return "ok", nil
		},
	}
	llmClient := &MockLLMClient{Decisions: []*usecase.LLMDecision{
		{Type: usecase.DecisionInvokeTool, ToolName: "run_terminal_command", ToolArgs: `{"command":"rm -rf /tmp/jun-test"}`},
		{Type: usecase.DecisionFinalizeResponse, Token: "done"},
	}}

	uc := mustNewWorkflow(t, usecase.WorkflowDeps{
		Sessions:      sessionRepo,
		Providers:     providerRepo,
		Telemetry:     NewMockTelemetryRepository(),
		LLM:           llmClient,
		MCPExecutor:   NewMockMCPServerExecutor(),
		Approvals:     &MockToolApprovalRepository{},
		ApprovalGate:  &MockToolApprovalGate{Approved: true},
		Security:      securityRepo,
		StandardTools: standardTools,
	})

	err := uc.Execute(ctx, usecase.ExecuteWorkflowRequest{
		SessionID:  "session-sec",
		Agent:      &domain.Agent{ID: "agent-1", Name: "Assistant"},
		UserPrompt: "clean up",
		Stream:     &MockWorkflowEventStream{},
	})
	if err != nil {
		t.Fatalf("expected the conversation to continue without native tools, got %v", err)
	}

	for _, tool := range llmClient.ReceivedTools {
		switch tool.Name {
		case "read_file", "write_file", "list_directory", "run_terminal_command":
			t.Errorf("native tool %q must not be offered when security settings cannot be read", tool.Name)
		}
	}
	if len(ranCommands) != 0 {
		t.Errorf("expected no command to run, got %v", ranCommands)
	}

	msgs, _ := sessionRepo.GetSessionMessages(ctx, "session-sec")
	var toolResult string
	for _, m := range msgs {
		if m.Sender == domain.SenderTool {
			toolResult = m.Content
		}
	}
	if toolResult != domain.ErrToolAccessDenied.Error() {
		t.Errorf("expected tool result %q, got %q", domain.ErrToolAccessDenied.Error(), toolResult)
	}
}

func TestExecuteAgentWorkflow_RejectsNilAgent(t *testing.T) {
	uc := mustNewWorkflow(t, usecase.WorkflowDeps{
		Sessions:    NewMockSessionRepository(),
		Providers:   NewMockLLMProviderRepository(),
		Telemetry:   NewMockTelemetryRepository(),
		LLM:         &MockLLMClient{},
		MCPExecutor: NewMockMCPServerExecutor(),
	})
	stream := &MockWorkflowEventStream{}

	err := uc.Execute(context.Background(), usecase.ExecuteWorkflowRequest{SessionID: "s", Stream: stream})

	if !errors.Is(err, usecase.ErrInvalidWorkflowRequest) {
		t.Fatalf("expected ErrInvalidWorkflowRequest, got %v", err)
	}
	if !errors.Is(stream.ErrReceived, usecase.ErrInvalidWorkflowRequest) {
		t.Errorf("expected the error to be streamed to the client, got %v", stream.ErrReceived)
	}
}
