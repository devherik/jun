// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"testing"

	"github.com/devherik/jun/harness/core/usecase"
)

func mustNewWorkflow(t *testing.T, deps usecase.WorkflowDeps) *usecase.ExecuteAgentWorkflowUseCase {
	t.Helper()
	uc, err := usecase.NewExecuteAgentWorkflowUseCase(deps)
	if err != nil {
		t.Fatalf("NewExecuteAgentWorkflowUseCase: %v", err)
	}
	return uc
}

// testWorkflowDeps lists the workflow collaborators a test wires; nil fields stay unwired.
type testWorkflowDeps struct {
	sessions   *MockSessionRepository
	providers  *MockLLMProviderRepository
	telemetry  *MockTelemetryRepository
	llm        *MockLLMClient
	models     *MockLLMModelRepository
	mcp        *MockMCPServerExecutor
	mcpCatalog *MockMCPServerManager
	rag        *MockRAGRepository
	approvals  *MockToolApprovalRepository
	gate       *MockToolApprovalGate
	security   *MockSecurityRepository
	tools      *MockStandardToolExecutor
}

func newTestWorkflow(t *testing.T, d testWorkflowDeps) *usecase.ExecuteAgentWorkflowUseCase {
	t.Helper()
	// A nil pointer stored in an interface is not a nil interface, so set only the wired ones.
	deps := usecase.WorkflowDeps{Sessions: d.sessions, Providers: d.providers, Telemetry: d.telemetry, LLM: d.llm}
	if d.models != nil {
		deps.Models = d.models
	}
	if d.mcp != nil {
		deps.MCPExecutor = d.mcp
	}
	if d.mcpCatalog != nil {
		deps.MCPTools = d.mcpCatalog
	}
	if d.rag != nil {
		deps.RAG = d.rag
	}
	if d.approvals != nil {
		deps.Approvals = d.approvals
	}
	if d.gate != nil {
		deps.ApprovalGate = d.gate
	}
	if d.security != nil {
		deps.Security = d.security
	}
	if d.tools != nil {
		deps.StandardTools = d.tools
	}
	return mustNewWorkflow(t, deps)
}
