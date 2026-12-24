// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
)

type resolutionCase struct {
	name            string
	provider        domain.LLMProvider
	models          []*domain.LLMModel // nil: no model repository wired
	override        string
	agentPrompt     string
	historySystem   string
	sessionOverride string
	wantModel       string
	wantInstruction string
}

func TestWorkflow_ResolvesModelAndInstruction(t *testing.T) {
	cases := []resolutionCase{
		{name: "override wins over the active model", provider: domain.ProviderGemini,
			models:   []*domain.LLMModel{{ID: "m1", ProviderID: "prov-1", ModelName: "gemini-active", IsActive: true}},
			override: "gemini-override", wantModel: "gemini-override"},
		{name: "active model of the provider", provider: domain.ProviderGemini,
			models: []*domain.LLMModel{
				{ID: "m1", ProviderID: "prov-1", ModelName: "gemini-inactive", IsActive: false},
				{ID: "m2", ProviderID: "prov-1", ModelName: "gemini-active", IsActive: true},
				{ID: "m3", ProviderID: "other", ModelName: "other-active", IsActive: true},
			},
			wantModel: "gemini-active"},
		{name: "Gemini default without models", provider: domain.ProviderGemini, models: []*domain.LLMModel{}, wantModel: "gemini-2.0-flash"},
		{name: "Gemini default without model repository", provider: domain.ProviderGemini, wantModel: "gemini-2.0-flash"},
		{name: "Ollama default", provider: domain.ProviderOllama, wantModel: "llama3.1"},
		{name: "other providers fall back to the provider name", provider: domain.ProviderOpenAI, wantModel: "OPENAI"},

		{name: "agent instructions win", provider: domain.ProviderGemini, agentPrompt: "agent", historySystem: "history",
			sessionOverride: "session", wantModel: "gemini-2.0-flash", wantInstruction: "agent"},
		{name: "SYSTEM message from history", provider: domain.ProviderGemini, historySystem: "history",
			sessionOverride: "session", wantModel: "gemini-2.0-flash", wantInstruction: "history"},
		{name: "session override", provider: domain.ProviderGemini, sessionOverride: "session",
			wantModel: "gemini-2.0-flash", wantInstruction: "session"},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			ctx := context.Background()
			sessionRepo := NewMockSessionRepository()
			providerRepo := NewMockLLMProviderRepository()
			_ = providerRepo.SaveProvider(ctx, &domain.LLMProviderConfig{ID: "prov-1", Provider: tc.provider, IsActive: true})
			_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "s", Title: "t", SystemPromptOverride: tc.sessionOverride})
			if tc.historySystem != "" {
				_ = sessionRepo.SaveMessage(ctx, &domain.Message{ID: "sys-1", SessionID: "s", Sender: domain.SenderSystem, Content: tc.historySystem})
			}
			var models *MockLLMModelRepository
			if tc.models != nil {
				models = NewMockLLMModelRepository()
				for _, m := range tc.models {
					_ = models.SaveModel(ctx, m)
				}
			}

			var gotModel, gotInstruction string
			llm := &MockLLMClient{GenerateFunc: func(_ context.Context, _ *domain.LLMProviderConfig, model, instruction string, _ []*domain.Message, _ []domain.ToolDefinition, _ usecase.TokenStreamFunc) (*usecase.LLMDecision, error) {
				gotModel, gotInstruction = model, instruction
				return &usecase.LLMDecision{Type: usecase.DecisionFinalizeResponse, Token: "ok"}, nil
			}}

			uc := newTestWorkflow(t, testWorkflowDeps{
				sessions: sessionRepo, providers: providerRepo, telemetry: NewMockTelemetryRepository(), llm: llm,
				models: models, mcp: NewMockMCPServerExecutor(),
			})
			if err := uc.Execute(ctx, usecase.ExecuteWorkflowRequest{
				SessionID: "s", UserPrompt: "hi", Stream: &MockWorkflowEventStream{}, ModelOverride: tc.override,
				Agent: &domain.Agent{ID: "a", Name: "Assistant", SystemInstructions: tc.agentPrompt},
			}); err != nil {
				t.Fatalf("Execute: %v", err)
			}
			if gotModel != tc.wantModel {
				t.Errorf("model = %q, want %q", gotModel, tc.wantModel)
			}
			if gotInstruction != tc.wantInstruction {
				t.Errorf("instruction = %q, want %q", gotInstruction, tc.wantInstruction)
			}
		})
	}
}

// Each failure before the loop is reported to the client and returned.
func TestWorkflow_SetupFailuresAreStreamed(t *testing.T) {
	ctx := context.Background()
	sessionRepo := NewMockSessionRepository()
	providerRepo := NewMockLLMProviderRepository() // no active provider
	stream := &MockWorkflowEventStream{}

	uc := newTestWorkflow(t, testWorkflowDeps{
		sessions: sessionRepo, providers: providerRepo, telemetry: NewMockTelemetryRepository(),
		llm: &MockLLMClient{}, mcp: NewMockMCPServerExecutor(),
	})
	err := uc.Execute(ctx, usecase.ExecuteWorkflowRequest{SessionID: "s", UserPrompt: "hi", Stream: stream, Agent: &domain.Agent{ID: "a"}})
	if err == nil {
		t.Fatal("expected an error without an active provider")
	}
	if stream.ErrReceived == nil {
		t.Error("the error was not streamed to the client")
	}
}
