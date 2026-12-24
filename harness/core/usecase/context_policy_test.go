// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"strings"
	"testing"
	"time"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
)

func TestContextPolicy_SanitizeHistory_ActiveTurnToolTruncation(t *testing.T) {
	policy := usecase.DefaultContextPolicy()
	policy.MaxToolResultChars = 100 // Set small threshold for testing

	hugeOutput := strings.Repeat("A", 500)
	originalToolMsg := &domain.Message{
		ID:        "msg-tool-1",
		SessionID: "sess-1",
		Sender:    domain.SenderTool,
		Content:   hugeOutput,
		CreatedAt: time.Now(),
	}

	history := []*domain.Message{
		{
			ID:        "msg-user-1",
			SessionID: "sess-1",
			Sender:    domain.SenderUser,
			Content:   "Run tool",
			CreatedAt: time.Now(),
		},
		{
			ID:        "msg-agent-1",
			SessionID: "sess-1",
			Sender:    domain.SenderAgent,
			Content:   `tool_call:{"name":"heavy_tool","args":{}}`,
			CreatedAt: time.Now(),
		},
		originalToolMsg,
	}

	sanitized := usecase.SanitizeHistoryForLLM(history, policy)

	if len(sanitized) != 3 {
		t.Fatalf("expected 3 sanitized messages, got %d", len(sanitized))
	}

	// Verify original message was NOT mutated (Immutability guarantee)
	if originalToolMsg.Content != hugeOutput {
		t.Fatalf("original message was mutated! Expected length 500, got %d", len(originalToolMsg.Content))
	}

	// Verify sanitized message content is truncated
	sanitizedToolMsg := sanitized[2]
	if len(sanitizedToolMsg.Content) >= len(hugeOutput) {
		t.Fatalf("sanitized tool output was not truncated: length %d", len(sanitizedToolMsg.Content))
	}

	if !strings.HasPrefix(sanitizedToolMsg.Content, strings.Repeat("A", 100)) {
		t.Errorf("expected sanitized content to start with first 100 chars")
	}

	if !strings.Contains(sanitizedToolMsg.Content, "[TRUNCATED:") {
		t.Errorf("expected sanitized content to contain truncation notice, got: %s", sanitizedToolMsg.Content)
	}

	if !strings.Contains(sanitizedToolMsg.Content, "500 characters") {
		t.Errorf("expected truncation notice to mention original length (500), got: %s", sanitizedToolMsg.Content)
	}
}

func TestContextPolicy_SanitizeHistory_HistoricalToolCollapsing(t *testing.T) {
	policy := usecase.DefaultContextPolicy()
	policy.MaxToolResultChars = 1000
	policy.MaxHistoricalToolResultChars = 50 // Very small for older turns

	oldToolOutput := strings.Repeat("H", 400)

	// Turn 1 (Historical - concluded with agent final response)
	turn1User := &domain.Message{ID: "m1", SessionID: "s1", Sender: domain.SenderUser, Content: "Turn 1 request"}
	turn1AgentCall := &domain.Message{ID: "m2", SessionID: "s1", Sender: domain.SenderAgent, Content: `tool_call:{"name":"old_tool","args":{}}`}
	turn1Tool := &domain.Message{ID: "m3", SessionID: "s1", Sender: domain.SenderTool, Content: oldToolOutput}
	turn1AgentFinal := &domain.Message{ID: "m4", SessionID: "s1", Sender: domain.SenderAgent, Content: "Turn 1 finalized"}

	// Turn 2 (Active turn - currently executing)
	activeUser := &domain.Message{ID: "m5", SessionID: "s1", Sender: domain.SenderUser, Content: "Turn 2 request"}
	activeAgentCall := &domain.Message{ID: "m6", SessionID: "s1", Sender: domain.SenderAgent, Content: `tool_call:{"name":"curr_tool","args":{}}`}
	activeTool := &domain.Message{ID: "m7", SessionID: "s1", Sender: domain.SenderTool, Content: strings.Repeat("C", 300)}

	history := []*domain.Message{
		turn1User,
		turn1AgentCall,
		turn1Tool,
		turn1AgentFinal,
		activeUser,
		activeAgentCall,
		activeTool,
	}

	sanitized := usecase.SanitizeHistoryForLLM(history, policy)

	if len(sanitized) != 7 {
		t.Fatalf("expected 7 messages in sanitized history, got %d", len(sanitized))
	}

	// Historical tool message (index 2) should be collapsed to <= 50 chars + truncation marker
	sanitizedOldTool := sanitized[2]
	if !strings.HasPrefix(sanitizedOldTool.Content, strings.Repeat("H", 50)) {
		t.Errorf("expected old tool message to be collapsed to 50 chars prefix, got: %s", sanitizedOldTool.Content)
	}
	if !strings.Contains(sanitizedOldTool.Content, "[TRUNCATED:") {
		t.Errorf("expected old tool message to have truncation notice")
	}

	// Active tool message (index 6) has 300 chars, which is under MaxToolResultChars (1000), so it should NOT be truncated
	sanitizedActiveTool := sanitized[6]
	if sanitizedActiveTool.Content != strings.Repeat("C", 300) {
		t.Errorf("active tool message should remain untruncated under threshold, got len: %d", len(sanitizedActiveTool.Content))
	}
}

func TestContextPolicy_SanitizeHistory_SlidingWindowAndAtomicPairing(t *testing.T) {
	policy := usecase.DefaultContextPolicy()
	policy.MaxRecentMessages = 5
	policy.PreserveFirstUserMessage = true

	// Build a sequence of 11 messages:
	history := []*domain.Message{
		{ID: "0", Sender: domain.SenderUser, Content: "Initial prompt"},
		{ID: "1", Sender: domain.SenderAgent, Content: "First answer"},
		{ID: "2", Sender: domain.SenderUser, Content: "Second prompt"},
		{ID: "3", Sender: domain.SenderAgent, Content: `tool_call:{"name":"T1"}`},
		{ID: "4", Sender: domain.SenderTool, Content: `T1 result`},
		{ID: "5", Sender: domain.SenderAgent, Content: "Second answer"},
		{ID: "6", Sender: domain.SenderUser, Content: "Third prompt"},
		{ID: "7", Sender: domain.SenderAgent, Content: `tool_call:{"name":"T2"}`},
		{ID: "8", Sender: domain.SenderTool, Content: `T2 result`},
		{ID: "9", Sender: domain.SenderAgent, Content: `tool_call:{"name":"T3"}`},
		{ID: "10", Sender: domain.SenderTool, Content: `T3 result`},
	}

	sanitized := usecase.SanitizeHistoryForLLM(history, policy)

	// Invariant 1: First user message is preserved
	if sanitized[0].Content != "Initial prompt" {
		t.Errorf("expected first message to be preserved initial prompt, got: %+v", sanitized[0])
	}

	// Invariant 2: Total sanitized count should be bounded around MaxRecentMessages + 1 (first user message)
	if len(sanitized) > 7 {
		t.Errorf("expected at most 7 messages, got %d", len(sanitized))
	}

	// Invariant 3: Atomic tool pairing check!
	// No message with sender=TOOL should exist without immediately preceding AGENT tool_call
	for i, msg := range sanitized {
		if msg.Sender == domain.SenderTool {
			if i == 0 {
				t.Fatalf("sanitized history starts with orphaned TOOL message at index 0")
			}
			prev := sanitized[i-1]
			if !domain.IsToolCallMessage(prev) {
				t.Fatalf("found orphaned TOOL message at index %d; previous was sender=%s content=%s", i, prev.Sender, prev.Content)
			}
		}
	}
}

func TestContextPolicy_SanitizeHistory_NoOrphanToolWhenWindowStartsOnTool(t *testing.T) {
	policy := usecase.DefaultContextPolicy()
	// Set window size such that a naive slice `len - 3` would land directly on index 2 (TOOL)
	policy.MaxRecentMessages = 3
	policy.PreserveFirstUserMessage = false

	history := []*domain.Message{
		{ID: "0", Sender: domain.SenderUser, Content: "Prompt"},
		{ID: "1", Sender: domain.SenderAgent, Content: `tool_call:{"name":"test"}`},
		{ID: "2", Sender: domain.SenderTool, Content: `tool output`},
		{ID: "3", Sender: domain.SenderAgent, Content: `final answer`},
		{ID: "4", Sender: domain.SenderUser, Content: "next question"},
	}

	sanitized := usecase.SanitizeHistoryForLLM(history, policy)

	for i, msg := range sanitized {
		if msg.Sender == domain.SenderTool {
			if i == 0 {
				t.Fatalf("orphaned TOOL message at index 0")
			}
			prev := sanitized[i-1]
			if !domain.IsToolCallMessage(prev) {
				t.Fatalf("TOOL at index %d has invalid predecessor: %+v", i, prev)
			}
		}
	}
}

func TestContextPolicy_SanitizeHistory_EmptyOrSmallHistory(t *testing.T) {
	policy := usecase.DefaultContextPolicy()

	if res := usecase.SanitizeHistoryForLLM(nil, policy); res != nil {
		t.Errorf("expected nil for nil history, got %v", res)
	}

	single := []*domain.Message{
		{ID: "1", Sender: domain.SenderUser, Content: "Hello"},
	}
	res := usecase.SanitizeHistoryForLLM(single, policy)
	if len(res) != 1 || res[0].Content != "Hello" {
		t.Errorf("unexpected result for single message: %+v", res)
	}
}

func TestContextPolicy_SanitizeHistory_HistoricalToolCallArgsTruncation(t *testing.T) {
	policy := usecase.DefaultContextPolicy()
	policy.MaxHistoricalToolCallArgsChars = 60

	bigArgs := `{"path":"big.go","content":"` + strings.Repeat("X", 400) + `"}`
	origContent, err := domain.FormatToolCallContent(domain.ToolCallPayload{
		Name:             "write_file",
		Args:             []byte(bigArgs),
		ThoughtSignature: "sig-preserve",
	})
	if err != nil {
		t.Fatalf("format tool call: %v", err)
	}

	turn1Call := &domain.Message{ID: "m2", SessionID: "s1", Sender: domain.SenderAgent, Content: origContent}
	activeArgs := `{"path":"active.go","content":"` + strings.Repeat("Y", 200) + `"}`
	activeCallContent, _ := domain.FormatToolCallContent(domain.ToolCallPayload{
		Name: "write_file",
		Args: []byte(activeArgs),
	})
	activeCall := &domain.Message{ID: "m6", SessionID: "s1", Sender: domain.SenderAgent, Content: activeCallContent}

	history := []*domain.Message{
		{ID: "m1", SessionID: "s1", Sender: domain.SenderUser, Content: "Turn 1"},
		turn1Call,
		{ID: "m3", SessionID: "s1", Sender: domain.SenderTool, Content: "ok"},
		{ID: "m4", SessionID: "s1", Sender: domain.SenderAgent, Content: "Done turn 1"},
		{ID: "m5", SessionID: "s1", Sender: domain.SenderUser, Content: "Turn 2"},
		activeCall,
		{ID: "m7", SessionID: "s1", Sender: domain.SenderTool, Content: "ok"},
	}

	sanitized := usecase.SanitizeHistoryForLLM(history, policy)

	// Immutability guarantee on original message
	if turn1Call.Content != origContent {
		t.Fatalf("original tool_call message was mutated")
	}

	// Historical tool_call args must be truncated and remain valid JSON
	parsedOld, err := domain.ParseToolCallMessage(sanitized[1])
	if err != nil {
		t.Fatalf("truncated historical tool_call must remain valid JSON: %v (content=%s)", err, sanitized[1].Content)
	}
	if parsedOld.Name != "write_file" {
		t.Errorf("expected tool name write_file, got %s", parsedOld.Name)
	}
	if parsedOld.ThoughtSignature != "sig-preserve" {
		t.Errorf("expected thought_signature sig-preserve, got %s", parsedOld.ThoughtSignature)
	}
	if len(parsedOld.Args) >= len(bigArgs) {
		t.Errorf("expected historical tool_call args to be truncated, got len=%d (was %d)", len(parsedOld.Args), len(bigArgs))
	}

	// Active turn tool_call args under MaxToolResultChars must remain intact
	parsedActive, err := domain.ParseToolCallMessage(sanitized[5])
	if err != nil {
		t.Fatalf("parse active tool_call: %v", err)
	}
	if string(parsedActive.Args) != activeArgs {
		t.Errorf("active turn tool_call args under MaxToolResultChars should not be truncated, got %s", string(parsedActive.Args))
	}
}

func TestContextPolicy_SanitizeHistory_TokenBudgetTrimsAndPreservesAtomicToolPair(t *testing.T) {
	policy := usecase.DefaultContextPolicy()
	policy.MaxRecentMessages = 100 // High message count so only token budget triggers
	policy.MaxHistoryTokens = 150  // ~600 chars budget
	policy.PreserveFirstUserMessage = true

	// Each message is ~200 chars (~50 tokens) except short tool calls
	chunk := strings.Repeat("Z", 200)
	history := []*domain.Message{
		{ID: "0", Sender: domain.SenderUser, Content: "Anchor goal"},
		{ID: "1", Sender: domain.SenderAgent, Content: "Old reply 1: " + chunk},
		{ID: "2", Sender: domain.SenderUser, Content: "Old user 2: " + chunk},
		{ID: "3", Sender: domain.SenderAgent, Content: "Old reply 2: " + chunk},
		{ID: "4", Sender: domain.SenderUser, Content: "Recent user prompt"},
		{ID: "5", Sender: domain.SenderAgent, Content: `tool_call:{"name":"read_file","args":{"path":"a.txt"}}`},
		{ID: "6", Sender: domain.SenderTool, Content: "Tool result: " + strings.Repeat("R", 160)},
		{ID: "7", Sender: domain.SenderAgent, Content: "Final answer"},
	}

	sanitized := usecase.SanitizeHistoryForLLM(history, policy)

	if len(sanitized) >= len(history) {
		t.Fatalf("expected token budget to trim history, got all %d messages", len(sanitized))
	}
	if sanitized[0].ID != "0" {
		t.Errorf("expected first user anchor to be preserved, got %+v", sanitized[0])
	}

	// Atomic tool pairing invariant
	for i, msg := range sanitized {
		if msg.Sender == domain.SenderTool {
			if i == 0 || !domain.IsToolCallMessage(sanitized[i-1]) {
				t.Fatalf("orphaned TOOL message at index %d", i)
			}
		}
	}
}
