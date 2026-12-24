// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
	"time"
)

var (
	// ErrNotToolCallMessage is returned when attempting to parse a message that does not follow the tool_call contract.
	ErrNotToolCallMessage = errors.New("message is not a tool call")

	// ErrInvalidToolCallPayload is returned when tool call payload lacks a tool name or contains malformed JSON.
	ErrInvalidToolCallPayload = errors.New("invalid tool call payload")
)

// ToolCallPrefix defines the wire prefix for agent messages encoding a tool invocation.
const ToolCallPrefix = "tool_call:"

// ToolCallPayload represents the structured content of a tool invocation message.
type ToolCallPayload struct {
	Name                  string          `json:"name"`
	Args                  json.RawMessage `json:"args"`
	ThoughtSignature      string          `json:"thought_signature,omitempty"`
	ThoughtSignatureCamel string          `json:"thoughtSignature,omitempty"`
}

// FormatToolCallContent encodes a ToolCallPayload into the canonical "tool_call:{...}" string.
func FormatToolCallContent(payload ToolCallPayload) (string, error) {
	if strings.TrimSpace(payload.Name) == "" {
		return "", ErrInvalidToolCallPayload
	}

	sig := payload.ThoughtSignature
	if sig == "" {
		sig = payload.ThoughtSignatureCamel
	}

	args := payload.Args
	if len(bytes.TrimSpace(args)) == 0 {
		args = json.RawMessage("{}")
	} else if !json.Valid(args) {
		return "", fmt.Errorf("%w: invalid args JSON", ErrInvalidToolCallPayload)
	}

	normalized := ToolCallPayload{
		Name:             payload.Name,
		Args:             args,
		ThoughtSignature: sig,
	}

	data, err := json.Marshal(normalized)
	if err != nil {
		return "", fmt.Errorf("%w: %v", ErrInvalidToolCallPayload, err)
	}

	return ToolCallPrefix + string(data), nil
}

// ParseToolCallContent parses a canonical "tool_call:{...}" string into a ToolCallPayload.
func ParseToolCallContent(content string) (*ToolCallPayload, error) {
	if !strings.HasPrefix(content, ToolCallPrefix) {
		return nil, ErrNotToolCallMessage
	}

	raw := strings.TrimPrefix(content, ToolCallPrefix)
	if strings.TrimSpace(raw) == "" {
		return nil, fmt.Errorf("%w: empty payload", ErrInvalidToolCallPayload)
	}

	var payload ToolCallPayload
	if err := json.Unmarshal([]byte(raw), &payload); err != nil {
		return nil, fmt.Errorf("%w: %v", ErrInvalidToolCallPayload, err)
	}

	if strings.TrimSpace(payload.Name) == "" {
		return nil, fmt.Errorf("%w: missing tool name", ErrInvalidToolCallPayload)
	}

	if payload.ThoughtSignature == "" && payload.ThoughtSignatureCamel != "" {
		payload.ThoughtSignature = payload.ThoughtSignatureCamel
	}
	payload.ThoughtSignatureCamel = ""

	if len(bytes.TrimSpace(payload.Args)) == 0 {
		payload.Args = json.RawMessage("{}")
	}

	return &payload, nil
}

// IsToolCallMessage checks if a message is an AGENT message representing a tool invocation.
func IsToolCallMessage(msg *Message) bool {
	if msg == nil {
		return false
	}
	return msg.Sender == SenderAgent && strings.HasPrefix(msg.Content, ToolCallPrefix)
}

// ParseToolCallMessage extracts and validates the ToolCallPayload from an AGENT message.
func ParseToolCallMessage(msg *Message) (*ToolCallPayload, error) {
	if msg == nil || msg.Sender != SenderAgent {
		return nil, ErrNotToolCallMessage
	}
	return ParseToolCallContent(msg.Content)
}

// NewToolCallMessage creates an immutable AGENT Message containing the formatted tool call.
func NewToolCallMessage(id, sessionID string, payload ToolCallPayload, createdAt time.Time) (*Message, error) {
	content, err := FormatToolCallContent(payload)
	if err != nil {
		return nil, err
	}

	return &Message{
		ID:        id,
		SessionID: sessionID,
		Sender:    SenderAgent,
		Content:   content,
		CreatedAt: createdAt,
	}, nil
}
