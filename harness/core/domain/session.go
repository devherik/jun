// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

import (
	"errors"
	"time"
)

var (
	ErrSessionNotFound = errors.New("session not found")
)

type MessageSender string

const (
	SenderUser   MessageSender = "USER"
	SenderAgent  MessageSender = "AGENT"
	SenderSystem MessageSender = "SYSTEM"
	SenderTool   MessageSender = "TOOL"
)

// ChatSession represents an isolated chronological sequence of communication.
type ChatSession struct {
	ID                   string // UUID v4
	Title                string
	CreatedAt            time.Time
	SystemPromptOverride string
}

// Message is an immutable entry within a ChatSession.
type Message struct {
	ID        string // UUID v4
	SessionID string
	Sender    MessageSender
	Content   string
	CreatedAt time.Time
}
