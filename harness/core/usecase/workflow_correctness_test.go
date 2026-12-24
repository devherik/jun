// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"
	"unicode/utf8"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
)

type correctnessFixture struct {
	sessions  *MockSessionRepository
	telemetry *MockTelemetryRepository
	llm       *MockLLMClient
	mcp       *MockMCPServerExecutor
	tools     *MockStandardToolExecutor
	readPaths []string
	stream    *MockWorkflowEventStream
}

func newCorrectnessFixture(t *testing.T, decisions ...*usecase.LLMDecision) *correctnessFixture {
	t.Helper()
	f := &correctnessFixture{
		sessions:  NewMockSessionRepository(),
		telemetry: NewMockTelemetryRepository(),
		llm:       &MockLLMClient{Decisions: decisions},
		mcp:       NewMockMCPServerExecutor(),
		stream:    &MockWorkflowEventStream{},
	}
	f.tools = &MockStandardToolExecutor{
		ReadFileFn: func(ctx context.Context, path string, settings *domain.SecuritySettings) (string, error) {
			f.readPaths = append(f.readPaths, path)
			return "file content", nil
		},
	}
	_ = f.sessions.CreateSession(context.Background(), &domain.ChatSession{ID: "s", Title: "t"})
	return f
}

func (f *correctnessFixture) run(t *testing.T, sessions usecase.SessionRepository, req usecase.ExecuteWorkflowRequest) error {
	t.Helper()
	providers := NewMockLLMProviderRepository()
	_ = providers.SaveProvider(context.Background(), &domain.LLMProviderConfig{ID: "p", Provider: domain.ProviderGemini, IsActive: true})
	if sessions == nil {
		sessions = f.sessions
	}
	uc := mustNewWorkflow(t, usecase.WorkflowDeps{
		Sessions:      sessions,
		Providers:     providers,
		Telemetry:     f.telemetry,
		LLM:           f.llm,
		MCPExecutor:   f.mcp,
		Approvals:     &MockToolApprovalRepository{},
		ApprovalGate:  &MockToolApprovalGate{Approved: true},
		Security:      NewMockSecurityRepository(),
		StandardTools: f.tools,
	})
	req.SessionID = "s"
	req.Agent = &domain.Agent{ID: "a", Name: "Assistant"}
	req.Stream = f.stream
	if req.UserPrompt == "" {
		req.UserPrompt = "go"
	}
	return uc.Execute(context.Background(), req)
}

func (f *correctnessFixture) messages(sender domain.MessageSender) []*domain.Message {
	all, _ := f.sessions.GetSessionMessages(context.Background(), "s")
	var out []*domain.Message
	for _, m := range all {
		if m.Sender == sender {
			out = append(out, m)
		}
	}
	return out
}

func invoke(tool, args string) *usecase.LLMDecision {
	return &usecase.LLMDecision{Type: usecase.DecisionInvokeTool, ToolName: tool, ToolArgs: args}
}

func TestWorkflow_ToolCallMessageIsValidJSONWhenArgsAreMissing(t *testing.T) {
	// Gemini leaves Args nil when the model omits them: json.Marshal of an empty RawMessage failed
	// and the persisted message was a bare "tool_call:", which the client cannot parse.
	f := newCorrectnessFixture(t, invoke("sql_query", ""))
	if err := f.run(t, nil, usecase.ExecuteWorkflowRequest{}); err != nil {
		t.Fatalf("Execute: %v", err)
	}

	var call *domain.ToolCallPayload
	for _, m := range f.messages(domain.SenderAgent) {
		if c, err := domain.ParseToolCallMessage(m); err == nil {
			call = c
		}
	}
	if call == nil || call.Name != "sql_query" || string(call.Args) != "{}" {
		t.Errorf("expected sql_query with {} args, got %+v", call)
	}
}

func TestWorkflow_InvalidToolArgumentsAreReportedNotExecuted(t *testing.T) {
	tests := map[string]string{
		"not JSON":          `path=/etc/passwd`,
		"wrong field type":  `{"path": 5}`,
		"not a JSON object": `["a.txt"]`,
	}
	for name, args := range tests {
		t.Run(name, func(t *testing.T) {
			f := newCorrectnessFixture(t, invoke("read_file", args))
			if err := f.run(t, nil, usecase.ExecuteWorkflowRequest{}); err != nil {
				t.Fatalf("Execute: %v", err)
			}
			if len(f.readPaths) != 0 {
				t.Fatalf("read_file must not run with unparseable arguments (ran with %q)", f.readPaths)
			}
			tool := f.messages(domain.SenderTool)
			if len(tool) != 1 || !strings.Contains(tool[0].Content, "Invalid arguments") {
				t.Errorf("expected an invalid-arguments result for the LLM, got %+v", tool)
			}
		})
	}
}

func TestWorkflow_RagSearchWithoutRepositoryRecordsAFailure(t *testing.T) {
	f := newCorrectnessFixture(t, invoke("rag_search", `{"query":"x"}`))
	if err := f.run(t, nil, usecase.ExecuteWorkflowRequest{}); err != nil {
		t.Fatalf("Execute: %v", err)
	}
	if len(f.telemetry.ToolCalls) != 1 || f.telemetry.ToolCalls[0].Status != domain.StatusFailure {
		t.Fatalf("expected one FAILURE tool call (the status used to be empty), got %+v", f.telemetry.ToolCalls)
	}
	if tool := f.messages(domain.SenderTool); len(tool) != 1 || tool[0].Content == "" {
		t.Errorf("expected an explanatory tool result, got %+v", tool)
	}
}

func TestWorkflow_ToolCompleteStreamsTheToolOutcomeStatus(t *testing.T) {
	tests := map[string]struct {
		readErr error
		want    domain.ToolCallStatus
	}{
		"tool succeeds": {readErr: nil, want: domain.StatusSuccess},
		"tool errors":   {readErr: errors.New("permission denied"), want: domain.StatusFailure},
	}
	for name, tc := range tests {
		t.Run(name, func(t *testing.T) {
			f := newCorrectnessFixture(t, invoke("read_file", `{"path":"a.txt"}`))
			f.tools.ReadFileFn = func(ctx context.Context, path string, settings *domain.SecuritySettings) (string, error) {
				return "file content", tc.readErr
			}
			if err := f.run(t, nil, usecase.ExecuteWorkflowRequest{}); err != nil {
				t.Fatalf("Execute: %v", err)
			}

			// Previously the client could only assume success: a failed tool rendered as a green step.
			if got := f.stream.ToolCompleteStatuses; len(got) != 1 || got[0] != tc.want {
				t.Fatalf("expected one streamed %s completion, got %v", tc.want, got)
			}
			if len(f.telemetry.ToolCalls) != 1 || f.telemetry.ToolCalls[0].Status != tc.want {
				t.Errorf("streamed status must match persisted telemetry, got %+v", f.telemetry.ToolCalls)
			}
		})
	}
}

func TestWorkflow_LoopLimitDoesNotQuoteThePreviousTurnsAnswer(t *testing.T) {
	f := newCorrectnessFixture(t, invoke("sql_query", `{"q":1}`), invoke("sql_query", `{"q":2}`))
	ctx := context.Background()
	_ = f.sessions.SaveMessage(ctx, &domain.Message{ID: "old-u", SessionID: "s", Sender: domain.SenderUser, Content: "earlier question"})
	_ = f.sessions.SaveMessage(ctx, &domain.Message{ID: "old-a", SessionID: "s", Sender: domain.SenderAgent, Content: "THE PREVIOUS ANSWER"})

	if err := f.run(t, nil, usecase.ExecuteWorkflowRequest{MaxLoops: 2}); err != nil {
		t.Fatalf("Execute: %v", err)
	}
	if strings.Contains(f.stream.FinalResponse, "THE PREVIOUS ANSWER") {
		t.Errorf("the loop-limit response quoted the previous turn's answer: %q", f.stream.FinalResponse)
	}
	if !strings.Contains(f.stream.FinalResponse, "maximum number of steps") {
		t.Errorf("expected the loop-limit note, got %q", f.stream.FinalResponse)
	}
}

func TestWorkflow_ToolRequestedOnTheLastTurnIsNotExecuted(t *testing.T) {
	// No tools are offered on the last turn; a model that asks for one anyway must not get it.
	f := newCorrectnessFixture(t, invoke("sql_query", `{}`))
	if err := f.run(t, nil, usecase.ExecuteWorkflowRequest{MaxLoops: 1}); err != nil {
		t.Fatalf("Execute: %v", err)
	}
	if len(f.mcp.ExecutedTools) != 0 {
		t.Errorf("tool executed on the last turn: %v", f.mcp.ExecutedTools)
	}
}

// toolCallSaveFailingRepo fails to persist tool_call messages only.
type toolCallSaveFailingRepo struct{ *MockSessionRepository }

func (r *toolCallSaveFailingRepo) SaveMessage(ctx context.Context, m *domain.Message) error {
	if domain.IsToolCallMessage(m) {
		return errors.New("disk full")
	}
	return r.MockSessionRepository.SaveMessage(ctx, m)
}

func TestWorkflow_FailingToPersistTheToolCallAbortsTheTurn(t *testing.T) {
	f := newCorrectnessFixture(t, invoke("sql_query", `{}`))
	err := f.run(t, &toolCallSaveFailingRepo{f.sessions}, usecase.ExecuteWorkflowRequest{})
	if err == nil {
		t.Fatal("expected the turn to fail when its tool_call cannot be persisted")
	}
	if len(f.mcp.ExecutedTools) != 0 {
		t.Errorf("the tool ran although its call was not recorded: %v", f.mcp.ExecutedTools)
	}
}

func TestWorkflow_UnsetPacingFallsBackToTheDocumentedDefault(t *testing.T) {
	f := newCorrectnessFixture(t, invoke("sql_query", `{}`))
	start := time.Now()
	// A partially filled policy (pacing left at 0) used to disable pacing, contradicting the field's doc.
	if err := f.run(t, nil, usecase.ExecuteWorkflowRequest{ContextPolicy: &usecase.ContextPolicy{MaxRecentMessages: 10}}); err != nil {
		t.Fatalf("Execute: %v", err)
	}
	if elapsed := time.Since(start); elapsed < 250*time.Millisecond {
		t.Errorf("expected the 300 ms default pacing after a fast tool, took %v", elapsed)
	}
}

func TestSanitizeHistoryForLLM_TruncationKeepsValidUTF8(t *testing.T) {
	history := []*domain.Message{
		{Sender: domain.SenderUser, Content: "q"},
		{Sender: domain.SenderTool, Content: strings.Repeat("ç", 100)}, // 2 bytes per rune
	}
	out := usecase.SanitizeHistoryForLLM(history, usecase.ContextPolicy{MaxToolResultChars: 51})
	if !utf8.ValidString(out[1].Content) {
		t.Errorf("truncation split a multi-byte character: %q", out[1].Content[:60])
	}
}
