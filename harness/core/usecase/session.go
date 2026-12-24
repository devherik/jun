// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"io"
	"strings"
	"time"

	"github.com/devherik/jun/harness/core/domain"
)

// CreateSessionInput holds the parameters required to initialize a chat session.
type CreateSessionInput struct {
	ID                   string
	Title                string
	SystemPromptOverride string
}

// CreateSessionUseCase encapsulates atomic session initialization and initial system prompt persistence.
type CreateSessionUseCase struct {
	repo SessionRepository
}

// NewCreateSessionUseCase constructs a new CreateSessionUseCase.
func NewCreateSessionUseCase(repo SessionRepository) *CreateSessionUseCase {
	return &CreateSessionUseCase{repo: repo}
}

// Execute creates the session and persists the initial system message if provided.
// If persisting the initial message fails, it cleans up the created session and returns an error (fail-closed).
func (uc *CreateSessionUseCase) Execute(ctx context.Context, input CreateSessionInput) (*domain.ChatSession, error) {
	if uc.repo == nil {
		return nil, errors.New("session repository is not initialized")
	}

	sessionID := strings.TrimSpace(input.ID)
	if sessionID == "" || len(sessionID) != 36 {
		sessionID = generateSessionUUID()
	}

	title := strings.TrimSpace(input.Title)
	if title == "" {
		title = "New Chat"
	}

	session := &domain.ChatSession{
		ID:                   sessionID,
		Title:                title,
		CreatedAt:            time.Now(),
		SystemPromptOverride: input.SystemPromptOverride,
	}

	if err := uc.repo.CreateSession(ctx, session); err != nil {
		return nil, fmt.Errorf("failed to create session: %w", err)
	}

	if input.SystemPromptOverride != "" {
		systemMsg := &domain.Message{
			ID:        generateSessionUUID(),
			SessionID: session.ID,
			Sender:    domain.SenderSystem,
			Content:   input.SystemPromptOverride,
			CreatedAt: time.Now(),
		}
		if err := uc.repo.SaveMessage(ctx, systemMsg); err != nil {
			// Rollback session creation to prevent orphan/incomplete sessions
			_ = uc.repo.DeleteSession(ctx, session.ID)
			return nil, fmt.Errorf("failed to persist initial system prompt: %w", err)
		}
	}

	return session, nil
}

// DeleteSessionUseCase encapsulates session deletion and cascading RAG summary removal.
type DeleteSessionUseCase struct {
	sessionRepo SessionWriter
	ragRepo     RAGRepository
}

// NewDeleteSessionUseCase constructs a new DeleteSessionUseCase.
func NewDeleteSessionUseCase(sessionRepo SessionWriter, ragRepo RAGRepository) *DeleteSessionUseCase {
	return &DeleteSessionUseCase{
		sessionRepo: sessionRepo,
		ragRepo:     ragRepo,
	}
}

// Execute removes the session and cleans up associated RAG session summary documents.
func (uc *DeleteSessionUseCase) Execute(ctx context.Context, sessionID string) error {
	if uc.sessionRepo == nil {
		return errors.New("session repository is not initialized")
	}
	if strings.TrimSpace(sessionID) == "" {
		return errors.New("session_id cannot be empty")
	}

	if err := uc.sessionRepo.DeleteSession(ctx, sessionID); err != nil {
		return err
	}

	if uc.ragRepo != nil {
		docName := fmt.Sprintf("session_summary:%s", sessionID)
		_ = uc.ragRepo.DeleteDocument(ctx, docName)
	}

	return nil
}

func generateSessionUUID() string {
	var uuid [16]byte
	_, _ = io.ReadFull(rand.Reader, uuid[:])
	uuid[6] = (uuid[6] & 0x0f) | 0x40 // Version 4
	uuid[8] = (uuid[8] & 0x3f) | 0x80 // RFC 4122 variant
	return fmt.Sprintf("%08x-%04x-%04x-%04x-%012x",
		uuid[0:4], uuid[4:6], uuid[6:8], uuid[8:10], uuid[10:16])
}
