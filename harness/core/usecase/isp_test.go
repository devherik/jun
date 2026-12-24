// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
)

// Minimal implementations satisfying ONLY the segregated role interfaces (ISP).
// None of these structs implement the fat CRUD methods (Delete, Update, Clear, etc.).

type minimalSessionStore struct {
	session  *domain.ChatSession
	messages []*domain.Message
}

func (m *minimalSessionStore) GetSession(ctx context.Context, id string) (*domain.ChatSession, error) {
	if m.session != nil && m.session.ID == id {
		return m.session, nil
	}
	return nil, domain.ErrSessionNotFound
}

func (m *minimalSessionStore) SaveMessage(ctx context.Context, msg *domain.Message) error {
	m.messages = append(m.messages, msg)
	return nil
}

func (m *minimalSessionStore) GetSessionMessages(ctx context.Context, sessionID string) ([]*domain.Message, error) {
	return m.messages, nil
}

type minimalActiveProviderReader struct {
	provider *domain.LLMProviderConfig
}

func (m *minimalActiveProviderReader) GetActiveProvider(ctx context.Context) (*domain.LLMProviderConfig, error) {
	return m.provider, nil
}

type minimalTelemetryRecorder struct {
	llmCalls  []*domain.LLMCallTelemetry
	toolCalls []*domain.ToolCallTelemetry
}

func (m *minimalTelemetryRecorder) LogLLMCall(ctx context.Context, log *domain.LLMCallTelemetry) error {
	m.llmCalls = append(m.llmCalls, log)
	return nil
}

func (m *minimalTelemetryRecorder) LogToolCall(ctx context.Context, log *domain.ToolCallTelemetry) error {
	m.toolCalls = append(m.toolCalls, log)
	return nil
}

type minimalModelLister struct {
	models []*domain.LLMModel
}

func (m *minimalModelLister) ListModels(ctx context.Context, providerID string) ([]*domain.LLMModel, error) {
	return m.models, nil
}

type minimalRAGSearcher struct {
	results []domain.DocumentChunkResult
}

func (m *minimalRAGSearcher) Search(ctx context.Context, query string, limit int) ([]domain.DocumentChunkResult, error) {
	return m.results, nil
}

type minimalApprovalWriter struct {
	saved []*domain.ToolApproval
}

func (m *minimalApprovalWriter) SaveApproval(ctx context.Context, approval *domain.ToolApproval) error {
	m.saved = append(m.saved, approval)
	return nil
}

type minimalSecurityReader struct {
	settings *domain.SecuritySettings
}

func (m *minimalSecurityReader) GetSecuritySettings(ctx context.Context) (*domain.SecuritySettings, error) {
	return m.settings, nil
}

type minimalSafeCommandReader struct {
	commands []*domain.SafeCommand
}

func (m *minimalSafeCommandReader) ListSafeCommands(ctx context.Context) ([]*domain.SafeCommand, error) {
	return m.commands, nil
}

// TestWorkflowDeps_AcceptsSegregatedInterfaces verifies that WorkflowDeps only requires the
// segregated interfaces needed for workflow execution, adhering to Interface Segregation Principle.
func TestWorkflowDeps_AcceptsSegregatedInterfaces(t *testing.T) {
	ctx := context.Background()

	sessStore := &minimalSessionStore{
		session: &domain.ChatSession{ID: "sess-isp", Title: "ISP Session"},
	}
	provReader := &minimalActiveProviderReader{
		provider: &domain.LLMProviderConfig{ID: "prov-1", Provider: domain.ProviderGemini, IsActive: true},
	}
	telemRecorder := &minimalTelemetryRecorder{}
	modelLister := &minimalModelLister{
		models: []*domain.LLMModel{{ID: "m1", ModelName: "gemini-2.0-flash", IsActive: true}},
	}
	ragSearcher := &minimalRAGSearcher{}
	approvalWriter := &minimalApprovalWriter{}
	secReader := &minimalSecurityReader{settings: domain.DefaultSecuritySettings()}

	llmClient := &MockLLMClient{
		Decisions: []*usecase.LLMDecision{
			{Type: usecase.DecisionFinalizeResponse, Token: "ISP verification success"},
		},
	}

	deps := usecase.WorkflowDeps{
		Sessions:  sessStore,
		Providers: provReader,
		Telemetry: telemRecorder,
		LLM:       llmClient,
		Models:    modelLister,
		RAG:       ragSearcher,
		Approvals: approvalWriter,
		Security:  secReader,
	}

	wf, err := usecase.NewExecuteAgentWorkflowUseCase(deps)
	if err != nil {
		t.Fatalf("NewExecuteAgentWorkflowUseCase with segregated interfaces failed: %v", err)
	}

	stream := &MockWorkflowEventStream{}
	err = wf.Execute(ctx, usecase.ExecuteWorkflowRequest{
		SessionID:  "sess-isp",
		UserPrompt: "Hello ISP",
		Stream:     stream,
		Agent:      &domain.Agent{ID: "agent-1", Name: "TestAgent"},
		ContextPolicy: &usecase.ContextPolicy{
			MinToolPacingDurationMs: -1,
		},
	})
	if err != nil {
		t.Fatalf("Execute workflow with segregated interfaces failed: %v", err)
	}

	if len(sessStore.messages) < 2 {
		t.Errorf("expected user and agent messages saved in minimal session store, got %d", len(sessStore.messages))
	}
	if len(telemRecorder.llmCalls) != 1 {
		t.Errorf("expected 1 LLM call recorded in minimal telemetry recorder, got %d", len(telemRecorder.llmCalls))
	}
}
