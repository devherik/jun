// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite_test

import (
	"context"
	"testing"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
	"github.com/devherik/jun/harness/infrastructure/persistence/sqlite"
	"github.com/google/uuid"
)

// TestArchiveChatSession_WithSQLite runs the ArchiveSession RPC flow against the real schema:
// load the session and its persisted messages, then archive them.
func TestArchiveChatSession_WithSQLite(t *testing.T) {
	manager, err := sqlite.NewDBManager(":memory:")
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer manager.Close()
	repo := sqlite.NewSessionRepository(manager.SQLDB())
	ctx := context.Background()

	session := &domain.ChatSession{ID: uuid.NewString(), Title: "Archive me", CreatedAt: time.Now()}
	if err := repo.CreateSession(ctx, session); err != nil {
		t.Fatalf("create session: %v", err)
	}
	for _, content := range []string{"Hello", "Hi there"} {
		msg := &domain.Message{ID: uuid.NewString(), SessionID: session.ID, Sender: domain.SenderUser, Content: content, CreatedAt: time.Now()}
		if err := repo.SaveMessage(ctx, msg); err != nil {
			t.Fatalf("save message: %v", err)
		}
	}

	loadedSession, _ := repo.GetSession(ctx, session.ID)
	loadedMessages, _ := repo.GetSessionMessages(ctx, session.ID)

	uc := usecase.NewArchiveChatSessionUseCase(repo, nil, nil, nil)
	if err := uc.Execute(ctx, usecase.ArchiveRequest{Session: loadedSession, Messages: loadedMessages}); err != nil {
		t.Fatalf("expected archive to succeed, got %v", err)
	}

	after, _ := repo.GetSessionMessages(ctx, session.ID)
	if len(after) != 2 {
		t.Errorf("expected messages to stay unchanged (2), got %d", len(after))
	}
}
