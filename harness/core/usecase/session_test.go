// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
)

type failingMessageSessionRepo struct {
	*MockSessionRepository
}

func (f *failingMessageSessionRepo) SaveMessage(ctx context.Context, message *domain.Message) error {
	return errors.New("simulated save message database failure")
}

func TestCreateSessionUseCase_Execute(t *testing.T) {
	ctx := context.Background()

	t.Run("successfully creates session without system prompt", func(t *testing.T) {
		repo := NewMockSessionRepository()
		uc := usecase.NewCreateSessionUseCase(repo)

		sess, err := uc.Execute(ctx, usecase.CreateSessionInput{
			Title: "Test Session",
		})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if sess.ID == "" || len(sess.ID) != 36 {
			t.Errorf("expected valid UUID, got %q", sess.ID)
		}
		if sess.Title != "Test Session" {
			t.Errorf("expected title 'Test Session', got %q", sess.Title)
		}

		stored, err := repo.GetSession(ctx, sess.ID)
		if err != nil {
			t.Fatalf("failed to get stored session: %v", err)
		}
		if stored.Title != "Test Session" {
			t.Errorf("expected stored title 'Test Session', got %q", stored.Title)
		}
	})

	t.Run("successfully creates session and persists initial system prompt message", func(t *testing.T) {
		repo := NewMockSessionRepository()
		uc := usecase.NewCreateSessionUseCase(repo)

		sess, err := uc.Execute(ctx, usecase.CreateSessionInput{
			Title:                "Architect Session",
			SystemPromptOverride: "You are an expert system architect.",
		})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}

		msgs, err := repo.GetSessionMessages(ctx, sess.ID)
		if err != nil {
			t.Fatalf("failed to get messages: %v", err)
		}
		if len(msgs) != 1 {
			t.Fatalf("expected 1 initial message, got %d", len(msgs))
		}
		if msgs[0].Sender != domain.SenderSystem {
			t.Errorf("expected sender SYSTEM, got %s", msgs[0].Sender)
		}
		if msgs[0].Content != "You are an expert system architect." {
			t.Errorf("unexpected content: %q", msgs[0].Content)
		}
	})

	t.Run("rolls back created session if saving initial system prompt message fails", func(t *testing.T) {
		repo := NewMockSessionRepository()
		failingRepo := &failingMessageSessionRepo{MockSessionRepository: repo}
		uc := usecase.NewCreateSessionUseCase(failingRepo)

		_, err := uc.Execute(ctx, usecase.CreateSessionInput{
			Title:                "Failed Session",
			SystemPromptOverride: "System instruction",
		})
		if err == nil {
			t.Fatal("expected error, got nil")
		}

		// Verify session was rolled back / deleted from repository
		sessions, _ := repo.ListSessions(ctx)
		if len(sessions) != 0 {
			t.Errorf("expected session to be rolled back, but found %d sessions", len(sessions))
		}
	})
}

func TestDeleteSessionUseCase_Execute(t *testing.T) {
	ctx := context.Background()

	t.Run("deletes session and cascades RAG summary deletion", func(t *testing.T) {
		sessionRepo := NewMockSessionRepository()
		ragRepo := NewMockRAGRepository()

		_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "session-1", Title: "Old"})
		_ = ragRepo.IndexDocument(ctx, "session_summary:session-1", []string{"Summary chunk"})

		uc := usecase.NewDeleteSessionUseCase(sessionRepo, ragRepo)
		err := uc.Execute(ctx, "session-1")
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}

		_, err = sessionRepo.GetSession(ctx, "session-1")
		if !errors.Is(err, domain.ErrSessionNotFound) {
			t.Errorf("expected ErrSessionNotFound, got %v", err)
		}

		// Verify RAG summary document deleted
		docs, _ := ragRepo.ListDocuments(ctx)
		for _, d := range docs {
			if d.Name == "session_summary:session-1" {
				t.Errorf("expected RAG summary to be deleted, but still exists")
			}
		}
	})

	t.Run("works safely when RAG repository is nil", func(t *testing.T) {
		sessionRepo := NewMockSessionRepository()
		_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "session-2", Title: "Solo"})

		uc := usecase.NewDeleteSessionUseCase(sessionRepo, nil)
		err := uc.Execute(ctx, "session-2")
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}

		_, err = sessionRepo.GetSession(ctx, "session-2")
		if !errors.Is(err, domain.ErrSessionNotFound) {
			t.Errorf("expected ErrSessionNotFound, got %v", err)
		}
	})
}
