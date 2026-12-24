// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain_test

import (
	"encoding/json"
	"errors"
	"testing"
	"time"

	"github.com/devherik/jun/harness/core/domain"
)

func TestToolCall_FormatAndParseContent_RoundTrip(t *testing.T) {
	payload := domain.ToolCallPayload{
		Name:             "read_file",
		Args:             json.RawMessage(`{"path":"/tmp/test.txt"}`),
		ThoughtSignature: "sig_abc123",
	}

	formatted, err := domain.FormatToolCallContent(payload)
	if err != nil {
		t.Fatalf("unexpected error formatting tool call: %v", err)
	}

	if formatted != `tool_call:{"name":"read_file","args":{"path":"/tmp/test.txt"},"thought_signature":"sig_abc123"}` {
		t.Errorf("unexpected formatted output: %s", formatted)
	}

	parsed, err := domain.ParseToolCallContent(formatted)
	if err != nil {
		t.Fatalf("unexpected error parsing formatted content: %v", err)
	}

	if parsed.Name != payload.Name {
		t.Errorf("expected tool name %s, got %s", payload.Name, parsed.Name)
	}
	if string(parsed.Args) != string(payload.Args) {
		t.Errorf("expected args %s, got %s", string(payload.Args), string(parsed.Args))
	}
	if parsed.ThoughtSignature != payload.ThoughtSignature {
		t.Errorf("expected thought signature %s, got %s", payload.ThoughtSignature, parsed.ThoughtSignature)
	}
}

func TestToolCall_FormatContent_RejectsEmptyName(t *testing.T) {
	payload := domain.ToolCallPayload{
		Name: "",
		Args: json.RawMessage(`{}`),
	}

	_, err := domain.FormatToolCallContent(payload)
	if !errors.Is(err, domain.ErrInvalidToolCallPayload) {
		t.Fatalf("expected ErrInvalidToolCallPayload, got: %v", err)
	}
}

func TestToolCall_FormatContent_NormalizesEmptyArgs(t *testing.T) {
	payload := domain.ToolCallPayload{
		Name: "list_files",
		Args: nil, // empty args should be normalized to {}
	}

	formatted, err := domain.FormatToolCallContent(payload)
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}

	parsed, err := domain.ParseToolCallContent(formatted)
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if string(parsed.Args) != "{}" {
		t.Errorf("expected empty args to normalize to '{}', got: %s", string(parsed.Args))
	}
}

func TestToolCall_ParseContent_ValidationErrors(t *testing.T) {
	tests := []struct {
		name        string
		content     string
		expectedErr error
	}{
		{
			name:        "missing prefix",
			content:     `{"name":"read_file","args":{}}`,
			expectedErr: domain.ErrNotToolCallMessage,
		},
		{
			name:        "invalid JSON after prefix",
			content:     `tool_call:{not valid json}`,
			expectedErr: domain.ErrInvalidToolCallPayload,
		},
		{
			name:        "missing tool name in JSON",
			content:     `tool_call:{"args":{}}`,
			expectedErr: domain.ErrInvalidToolCallPayload,
		},
		{
			name:        "bare prefix without JSON",
			content:     `tool_call:`,
			expectedErr: domain.ErrInvalidToolCallPayload,
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			_, err := domain.ParseToolCallContent(tc.content)
			if !errors.Is(err, tc.expectedErr) {
				t.Errorf("expected error %v, got: %v", tc.expectedErr, err)
			}
		})
	}
}

func TestToolCall_IsToolCallMessage(t *testing.T) {
	tests := []struct {
		name     string
		msg      *domain.Message
		expected bool
	}{
		{
			name:     "nil message",
			msg:      nil,
			expected: false,
		},
		{
			name: "agent with tool_call prefix",
			msg: &domain.Message{
				Sender:  domain.SenderAgent,
				Content: `tool_call:{"name":"query"}`,
			},
			expected: true,
		},
		{
			name: "agent normal message",
			msg: &domain.Message{
				Sender:  domain.SenderAgent,
				Content: `Here is the response.`,
			},
			expected: false,
		},
		{
			name: "tool sender with tool_call prefix",
			msg: &domain.Message{
				Sender:  domain.SenderTool,
				Content: `tool_call:{"name":"query"}`,
			},
			expected: false,
		},
		{
			name: "user sender with tool_call prefix",
			msg: &domain.Message{
				Sender:  domain.SenderUser,
				Content: `tool_call:{"name":"query"}`,
			},
			expected: false,
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if got := domain.IsToolCallMessage(tc.msg); got != tc.expected {
				t.Errorf("expected %v, got %v", tc.expected, got)
			}
		})
	}
}

func TestToolCall_ParseToolCallMessage(t *testing.T) {
	agentMsg := &domain.Message{
		ID:        "msg-123",
		SessionID: "sess-456",
		Sender:    domain.SenderAgent,
		Content:   `tool_call:{"name":"terminal_run","args":{"cmd":"ls"}}`,
	}

	payload, err := domain.ParseToolCallMessage(agentMsg)
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if payload.Name != "terminal_run" {
		t.Errorf("expected terminal_run, got %s", payload.Name)
	}

	userMsg := &domain.Message{
		Sender:  domain.SenderUser,
		Content: `tool_call:{"name":"terminal_run","args":{"cmd":"ls"}}`,
	}
	_, err = domain.ParseToolCallMessage(userMsg)
	if !errors.Is(err, domain.ErrNotToolCallMessage) {
		t.Errorf("expected ErrNotToolCallMessage for user message, got: %v", err)
	}
}

func TestToolCall_NewToolCallMessage(t *testing.T) {
	now := time.Now()
	payload := domain.ToolCallPayload{
		Name: "bash",
		Args: json.RawMessage(`{"cmd":"pwd"}`),
	}

	msg, err := domain.NewToolCallMessage("m-1", "s-1", payload, now)
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}

	if msg.ID != "m-1" || msg.SessionID != "s-1" {
		t.Errorf("unexpected identifiers: %+v", msg)
	}
	if msg.Sender != domain.SenderAgent {
		t.Errorf("expected SenderAgent, got %s", msg.Sender)
	}
	if !domain.IsToolCallMessage(msg) {
		t.Errorf("expected message to be recognized as tool_call")
	}
	if msg.CreatedAt != now {
		t.Errorf("expected CreatedAt %v, got %v", now, msg.CreatedAt)
	}
}
