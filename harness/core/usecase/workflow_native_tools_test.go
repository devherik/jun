// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

// nativeToolCase pins down how one tool call is dispatched: which backend runs, what the LLM gets
// back as the TOOL message, and how the call is recorded in telemetry.
type nativeToolCase struct {
	name     string
	toolName string
	args     string

	tools    *MockStandardToolExecutor // nil: no native tool executor wired
	settings *domain.SecuritySettings  // nil: defaults
	safe     []string                  // safe command patterns
	rag      *MockRAGRepository        // nil: no knowledge base wired

	wantResult   string // exact TOOL message, unless wantContains is set
	wantContains string
	wantStatus   domain.ToolCallStatus
	wantApproval bool   // the user was asked to approve
	wantMCP      bool   // the call was routed to the MCP executor
	wantAbsent   string // substring that must not appear in the TOOL message
}

type nativeToolRun struct {
	toolMsg   string
	telemetry []*domain.ToolCallTelemetry
	gate      *MockToolApprovalGate
	mcp       *MockMCPServerExecutor
}

func runNativeToolCase(t *testing.T, tc nativeToolCase) nativeToolRun {
	t.Helper()
	ctx := context.Background()

	sessionRepo := NewMockSessionRepository()
	providerRepo := NewMockLLMProviderRepository()
	_ = providerRepo.SaveProvider(ctx, &domain.LLMProviderConfig{ID: "prov-1", Provider: domain.ProviderGemini, IsActive: true})
	_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "session-native", Title: "Native"})

	securityRepo := NewMockSecurityRepository()
	if tc.settings != nil {
		securityRepo.Settings = tc.settings
	}
	for _, p := range tc.safe {
		_, _ = securityRepo.AddSafeCommand(ctx, p)
	}

	telemetry := NewMockTelemetryRepository()
	mcp := NewMockMCPServerExecutor()
	mcp.Results[tc.toolName] = &usecase.MCPResult{Content: "mcp result"}
	gate := &MockToolApprovalGate{Approved: true}

	uc := newTestWorkflow(t, testWorkflowDeps{
		sessions:  sessionRepo,
		providers: providerRepo,
		telemetry: telemetry,
		llm: &MockLLMClient{Decisions: []*usecase.LLMDecision{
			{Type: usecase.DecisionInvokeTool, ToolName: tc.toolName, ToolArgs: tc.args},
			{Type: usecase.DecisionFinalizeResponse, Token: "done"},
		}},
		mcp:       mcp,
		rag:       tc.rag,
		approvals: &MockToolApprovalRepository{},
		gate:      gate,
		security:  securityRepo,
		tools:     tc.tools,
	})

	err := uc.Execute(ctx, usecase.ExecuteWorkflowRequest{
		SessionID:     "session-native",
		Agent:         &domain.Agent{ID: "agent-1", Name: "Assistant"},
		UserPrompt:    "use the tool",
		Stream:        &MockWorkflowEventStream{},
		ContextPolicy: &usecase.ContextPolicy{MinToolPacingDurationMs: -1},
	})
	if err != nil {
		t.Fatalf("unexpected workflow error: %v", err)
	}

	run := nativeToolRun{telemetry: telemetry.ToolCalls, gate: gate, mcp: mcp}
	msgs, _ := sessionRepo.GetSessionMessages(ctx, "session-native")
	for _, m := range msgs {
		if m.Sender == domain.SenderTool {
			run.toolMsg = m.Content
		}
	}
	return run
}

func ragWithChunks(n int) *MockRAGRepository {
	repo := &MockRAGRepository{}
	for i := 0; i < n; i++ {
		repo.Chunks = append(repo.Chunks, &domain.DocumentChunk{ID: int64(i + 1), Content: fmt.Sprintf("fact-%d", i)})
	}
	return repo
}

func TestWorkflow_NativeToolDispatch(t *testing.T) {
	fileToolsOff := domain.DefaultSecuritySettings()
	fileToolsOff.AllowFileTools = false
	terminalOff := domain.DefaultSecuritySettings()
	terminalOff.AllowTerminalTool = false
	noHITL := domain.DefaultSecuritySettings()
	noHITL.RequireTerminalHITL = false

	ioErr := errors.New("disk on fire")
	var writtenPath, writtenContent, listedPath, ranCommand, ranCwd string

	cases := []nativeToolCase{
		// read_file
		{name: "read_file success", toolName: "read_file", args: `{"path":"a.txt"}`,
			tools:      &MockStandardToolExecutor{},
			wantResult: "mock file content", wantStatus: domain.StatusSuccess},
		{name: "read_file executor error", toolName: "read_file", args: `{"path":"a.txt"}`,
			tools: &MockStandardToolExecutor{ReadFileFn: func(context.Context, string, *domain.SecuritySettings) (string, error) {
				return "", ioErr
			}},
			wantResult: "disk on fire", wantStatus: domain.StatusFailure},
		{name: "read_file disabled", toolName: "read_file", args: `{"path":"a.txt"}`,
			tools: &MockStandardToolExecutor{}, settings: fileToolsOff,
			wantResult: domain.ErrToolAccessDenied.Error(), wantStatus: domain.StatusFailure},
		{name: "read_file wrong arg type", toolName: "read_file", args: `{"path":7}`,
			tools:        &MockStandardToolExecutor{},
			wantContains: `Invalid arguments for tool "read_file"`, wantStatus: domain.StatusFailure},
		{name: "read_file without native executor goes to MCP", toolName: "read_file", args: `{"path":"a.txt"}`,
			wantResult: "mcp result", wantStatus: domain.StatusSuccess, wantApproval: true, wantMCP: true},

		// write_file
		{name: "write_file success", toolName: "write_file", args: `{"path":"b.txt","content":"hello"}`,
			tools: &MockStandardToolExecutor{WriteFileFn: func(_ context.Context, path, content string, _ *domain.SecuritySettings) error {
				writtenPath, writtenContent = path, content
				return nil
			}},
			wantResult: "Successfully wrote 5 bytes to b.txt", wantStatus: domain.StatusSuccess},
		{name: "write_file executor error", toolName: "write_file", args: `{"path":"b.txt","content":"x"}`,
			tools: &MockStandardToolExecutor{WriteFileFn: func(context.Context, string, string, *domain.SecuritySettings) error {
				return ioErr
			}},
			wantResult: "disk on fire", wantStatus: domain.StatusFailure},
		{name: "write_file disabled", toolName: "write_file", args: `{"path":"b.txt","content":"x"}`,
			tools: &MockStandardToolExecutor{}, settings: fileToolsOff,
			wantResult: domain.ErrToolAccessDenied.Error(), wantStatus: domain.StatusFailure},
		{name: "write_file wrong arg type", toolName: "write_file", args: `{"path":"b.txt","content":1}`,
			tools:        &MockStandardToolExecutor{},
			wantContains: `Invalid arguments for tool "write_file"`, wantStatus: domain.StatusFailure},
		{name: "write_file without native executor goes to MCP", toolName: "write_file", args: `{"path":"b.txt"}`,
			wantResult: "mcp result", wantStatus: domain.StatusSuccess, wantApproval: true, wantMCP: true},

		// list_directory
		{name: "list_directory success", toolName: "list_directory", args: `{"path":"dir"}`,
			tools: &MockStandardToolExecutor{ListDirFn: func(_ context.Context, path string, _ *domain.SecuritySettings) ([]domain.DirectoryEntry, error) {
				listedPath = path
				return []domain.DirectoryEntry{{Name: "x.go", IsDir: false, Size: 3}}, nil
			}},
			wantContains: `"x.go"`, wantStatus: domain.StatusSuccess},
		{name: "list_directory executor error", toolName: "list_directory", args: `{"path":"dir"}`,
			tools: &MockStandardToolExecutor{ListDirFn: func(context.Context, string, *domain.SecuritySettings) ([]domain.DirectoryEntry, error) {
				return nil, ioErr
			}},
			wantResult: "disk on fire", wantStatus: domain.StatusFailure},
		{name: "list_directory disabled", toolName: "list_directory", args: `{"path":"dir"}`,
			tools: &MockStandardToolExecutor{}, settings: fileToolsOff,
			wantResult: domain.ErrToolAccessDenied.Error(), wantStatus: domain.StatusFailure},
		{name: "list_directory wrong arg type", toolName: "list_directory", args: `{"path":[]}`,
			tools:        &MockStandardToolExecutor{},
			wantContains: `Invalid arguments for tool "list_directory"`, wantStatus: domain.StatusFailure},

		// run_terminal_command
		{name: "terminal allowlisted runs without approval", toolName: "run_terminal_command", args: `{"command":"ls -la","cwd":"sub"}`,
			tools: &MockStandardToolExecutor{RunCommandFn: func(_ context.Context, command, cwd string, _ *domain.SecuritySettings) (string, error) {
				ranCommand, ranCwd = command, cwd
				return "listing", nil
			}},
			safe:       []string{"ls"},
			wantResult: "listing", wantStatus: domain.StatusSuccess},
		{name: "terminal without HITL runs without approval", toolName: "run_terminal_command", args: `{"command":"make build"}`,
			tools: &MockStandardToolExecutor{}, settings: noHITL,
			wantResult: "mock command output", wantStatus: domain.StatusSuccess},
		{name: "terminal unsafe asks for approval", toolName: "run_terminal_command", args: `{"command":"rm -rf build"}`,
			tools:      &MockStandardToolExecutor{},
			wantResult: "mock command output", wantStatus: domain.StatusSuccess, wantApproval: true},
		{name: "terminal executor error", toolName: "run_terminal_command", args: `{"command":"ls"}`,
			tools: &MockStandardToolExecutor{RunCommandFn: func(context.Context, string, string, *domain.SecuritySettings) (string, error) {
				return "", ioErr
			}},
			safe:       []string{"ls"},
			wantResult: "disk on fire", wantStatus: domain.StatusFailure},
		{name: "terminal disabled", toolName: "run_terminal_command", args: `{"command":"ls"}`,
			tools: &MockStandardToolExecutor{}, settings: terminalOff,
			wantResult: domain.ErrToolAccessDenied.Error(), wantStatus: domain.StatusFailure},
		{name: "terminal wrong arg type", toolName: "run_terminal_command", args: `{"command":true}`,
			tools:        &MockStandardToolExecutor{},
			wantContains: `Invalid arguments for tool "run_terminal_command"`, wantStatus: domain.StatusFailure},
		{name: "terminal without native executor goes to MCP", toolName: "run_terminal_command", args: `{"command":"ls"}`,
			wantResult: "mcp result", wantStatus: domain.StatusSuccess, wantApproval: true, wantMCP: true},

		// rag_search
		{name: "rag_search default limit is 5", toolName: "rag_search", args: `{"query":"q"}`,
			rag:          ragWithChunks(7),
			wantContains: "fact-4", wantAbsent: "fact-5", wantStatus: domain.StatusSuccess},
		{name: "rag_search error", toolName: "rag_search", args: `{"query":"q","limit":2}`,
			rag:          &MockRAGRepository{ErrToReturn: ioErr},
			wantContains: "Error performing RAG search: disk on fire", wantStatus: domain.StatusFailure},
		{name: "rag_search wrong arg type", toolName: "rag_search", args: `{"query":1}`,
			rag:          &MockRAGRepository{},
			wantContains: `Invalid arguments for tool "rag_search"`, wantStatus: domain.StatusFailure},
		{name: "rag_search without knowledge base", toolName: "rag_search", args: `{"query":"q"}`,
			wantContains: "no knowledge base is configured", wantStatus: domain.StatusFailure},

		// anything else
		{name: "unknown tool goes to MCP with approval", toolName: "github_search", args: `{"q":"x"}`,
			tools:      &MockStandardToolExecutor{},
			wantResult: "mcp result", wantStatus: domain.StatusSuccess, wantApproval: true, wantMCP: true},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			run := runNativeToolCase(t, tc)

			if tc.wantContains != "" {
				if !strings.Contains(run.toolMsg, tc.wantContains) {
					t.Errorf("TOOL message = %q, want it to contain %q", run.toolMsg, tc.wantContains)
				}
			} else if run.toolMsg != tc.wantResult {
				t.Errorf("TOOL message = %q, want %q", run.toolMsg, tc.wantResult)
			}
			if tc.wantAbsent != "" && strings.Contains(run.toolMsg, tc.wantAbsent) {
				t.Errorf("TOOL message = %q, must not contain %q", run.toolMsg, tc.wantAbsent)
			}
			if len(run.telemetry) != 1 {
				t.Fatalf("expected 1 tool telemetry row, got %d", len(run.telemetry))
			}
			if got := run.telemetry[0]; got.Status != tc.wantStatus || got.ToolName != tc.toolName || got.Arguments != tc.args {
				t.Errorf("telemetry = {%s %s %s}, want {%s %s %s}", got.ToolName, got.Arguments, got.Status, tc.toolName, tc.args, tc.wantStatus)
			}
			if asked := len(run.gate.WaitCalls) > 0; asked != tc.wantApproval {
				t.Errorf("approval requested = %v, want %v", asked, tc.wantApproval)
			}
			if routed := len(run.mcp.ExecutedTools) > 0; routed != tc.wantMCP {
				t.Errorf("routed to MCP = %v, want %v", routed, tc.wantMCP)
			}
		})
	}

	if writtenPath != "b.txt" || writtenContent != "hello" {
		t.Errorf("write_file got (%q, %q), want (b.txt, hello)", writtenPath, writtenContent)
	}
	if listedPath != "dir" {
		t.Errorf("list_directory got %q, want dir", listedPath)
	}
	if ranCommand != "ls -la" || ranCwd != "sub" {
		t.Errorf("run_terminal_command got (%q, %q), want (ls -la, sub)", ranCommand, ranCwd)
	}
}

// The agent's own definitions come first, then native tools whose backend is wired and whose
// settings allow them, then MCP tools; on a name clash the earlier definition wins.
func TestWorkflow_OfferedTools(t *testing.T) {
	fileToolsOff := domain.DefaultSecuritySettings()
	fileToolsOff.AllowFileTools = false

	cases := []struct {
		name     string
		tools    *MockStandardToolExecutor
		settings *domain.SecuritySettings
		rag      *MockRAGRepository
		mcpTools []domain.ToolDefinition
		agent    []domain.ToolDefinition
		want     []string
	}{
		{name: "nothing wired", want: nil},
		{name: "everything wired", tools: &MockStandardToolExecutor{}, rag: &MockRAGRepository{},
			mcpTools: []domain.ToolDefinition{{Name: "github_search"}},
			want:     []string{"rag_search", "read_file", "write_file", "list_directory", "run_terminal_command", "github_search"}},
		{name: "file tools disabled", tools: &MockStandardToolExecutor{}, settings: fileToolsOff,
			want: []string{"run_terminal_command"}},
		{name: "agent definitions come first and win", tools: &MockStandardToolExecutor{}, rag: &MockRAGRepository{},
			agent:    []domain.ToolDefinition{{Name: "read_file", Description: "agent version"}},
			mcpTools: []domain.ToolDefinition{{Name: "read_file"}, {Name: "fetch"}},
			want:     []string{"read_file", "rag_search", "write_file", "list_directory", "run_terminal_command", "fetch"}},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			ctx := context.Background()
			sessionRepo := NewMockSessionRepository()
			providerRepo := NewMockLLMProviderRepository()
			_ = providerRepo.SaveProvider(ctx, &domain.LLMProviderConfig{ID: "prov-1", Provider: domain.ProviderGemini, IsActive: true})
			_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "s", Title: "t"})
			securityRepo := NewMockSecurityRepository()
			if tc.settings != nil {
				securityRepo.Settings = tc.settings
			}
			var catalog *MockMCPServerManager
			if tc.mcpTools != nil {
				catalog = NewMockMCPServerManager()
				catalog.StartedServers["srv"] = &domain.MCPServer{Name: "srv"}
				catalog.ServerTools["srv"] = tc.mcpTools
			}
			llm := &MockLLMClient{Decisions: []*usecase.LLMDecision{{Type: usecase.DecisionFinalizeResponse, Token: "ok"}}}

			uc := newTestWorkflow(t, testWorkflowDeps{
				sessions: sessionRepo, providers: providerRepo, telemetry: NewMockTelemetryRepository(), llm: llm,
				mcp: NewMockMCPServerExecutor(), mcpCatalog: catalog, rag: tc.rag, security: securityRepo, tools: tc.tools,
			})
			if err := uc.Execute(ctx, usecase.ExecuteWorkflowRequest{
				SessionID: "s", UserPrompt: "hi", Stream: &MockWorkflowEventStream{},
				Agent: &domain.Agent{ID: "a", Name: "Assistant", AllowedTools: tc.agent},
			}); err != nil {
				t.Fatalf("Execute: %v", err)
			}

			var got []string
			for _, d := range llm.ReceivedTools {
				got = append(got, d.Name)
			}
			if strings.Join(got, ",") != strings.Join(tc.want, ",") {
				t.Errorf("offered tools = %v, want %v", got, tc.want)
			}
			if tc.agent != nil && llm.ReceivedTools[0].Description != "agent version" {
				t.Errorf("agent definition of read_file was replaced: %+v", llm.ReceivedTools[0])
			}
		})
	}
}
