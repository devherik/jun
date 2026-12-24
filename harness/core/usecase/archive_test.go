// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"testing"
	"time"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
)

func TestArchiveChatSession_Success(t *testing.T) {
	repo := NewMockSessionRepository()
	uc := usecase.NewArchiveChatSessionUseCase(repo, nil, nil, nil)

	session := &domain.ChatSession{
		ID:                   "session-1-uuid-v4-like-length-36--",
		Title:                "Test Session",
		CreatedAt:            time.Now(),
		SystemPromptOverride: "",
	}

	messages := []*domain.Message{
		{
			ID:        "msg-1-uuid-v4-like-length-36------",
			SessionID: session.ID,
			Sender:    domain.SenderUser,
			Content:   "Hello",
			CreatedAt: time.Now(),
		},
		{
			ID:        "msg-2-uuid-v4-like-length-36------",
			SessionID: session.ID,
			Sender:    domain.SenderAgent,
			Content:   "Hi there",
			CreatedAt: time.Now().Add(time.Second),
		},
	}

	req := usecase.ArchiveRequest{
		Session:         session,
		Messages:        messages,
		MaxHistoryLimit: 10,
	}

	err := uc.Execute(context.Background(), req)
	if err != nil {
		t.Fatalf("expected no error, got %v", err)
	}

	// Verify session saved
	savedSession, err := repo.GetSession(context.Background(), session.ID)
	if err != nil {
		t.Fatalf("failed to retrieve saved session: %v", err)
	}
	if savedSession.Title != session.Title {
		t.Errorf("expected title %q, got %q", session.Title, savedSession.Title)
	}

	// Verify messages saved
	savedMsgs, err := repo.GetSessionMessages(context.Background(), session.ID)
	if err != nil {
		t.Fatalf("failed to retrieve saved messages: %v", err)
	}
	if len(savedMsgs) != len(messages) {
		t.Errorf("expected %d messages, got %d", len(messages), len(savedMsgs))
	}
}

func TestArchiveChatSession_PruneHistory(t *testing.T) {
	repo := NewMockSessionRepository()

	// Populate repo with some existing sessions
	now := time.Now()
	s1 := &domain.ChatSession{ID: "session-1-uuid-v4-like-length-36--", Title: "S1", CreatedAt: now.Add(-3 * time.Hour)}
	s2 := &domain.ChatSession{ID: "session-2-uuid-v4-like-length-36--", Title: "S2", CreatedAt: now.Add(-2 * time.Hour)}
	s3 := &domain.ChatSession{ID: "session-3-uuid-v4-like-length-36--", Title: "S3", CreatedAt: now.Add(-1 * time.Hour)}

	_ = repo.CreateSession(context.Background(), s1)
	_ = repo.CreateSession(context.Background(), s2)
	_ = repo.CreateSession(context.Background(), s3)

	uc := usecase.NewArchiveChatSessionUseCase(repo, nil, nil, nil)

	// New session
	newSession := &domain.ChatSession{
		ID:        "session-4-uuid-v4-like-length-36--",
		Title:     "S4",
		CreatedAt: now,
	}

	req := usecase.ArchiveRequest{
		Session:         newSession,
		Messages:        []*domain.Message{},
		MaxHistoryLimit: 3, // Only keep 3 sessions. Since we have s1, s2, s3 and are adding s4, the oldest (s1) must be deleted.
	}

	err := uc.Execute(context.Background(), req)
	if err != nil {
		t.Fatalf("expected no error, got %v", err)
	}

	// s1 should be deleted (oldest)
	_, err = repo.GetSession(context.Background(), s1.ID)
	if err == nil {
		t.Error("expected s1 (oldest session) to be pruned")
	}

	// s2, s3, s4 should still exist
	for _, id := range []string{s2.ID, s3.ID, newSession.ID} {
		_, err = repo.GetSession(context.Background(), id)
		if err != nil {
			t.Errorf("expected session %s to remain in history", id)
		}
	}
}

func TestArchiveChatSession_RepositoryError(t *testing.T) {
	repo := NewMockSessionRepository()
	expectedErr := errors.New("database failure")
	repo.SetError(expectedErr)

	uc := usecase.NewArchiveChatSessionUseCase(repo, nil, nil, nil)
	session := &domain.ChatSession{ID: "session-1-uuid-v4-like-length-36--", Title: "S1"}

	req := usecase.ArchiveRequest{
		Session:  session,
		Messages: []*domain.Message{},
	}

	err := uc.Execute(context.Background(), req)
	if !errors.Is(err, expectedErr) {
		t.Fatalf("expected error %v, got %v", expectedErr, err)
	}
}

func TestArchiveChatSession_WithSummarization(t *testing.T) {
	sessionRepo := NewMockSessionRepository()
	providerRepo := NewMockLLMProviderRepository()
	llmClient := &MockLLMClient{}
	ragRepo := NewMockRAGRepository()

	provider := &domain.LLMProviderConfig{
		ID:       "prov-1",
		Provider: domain.ProviderGemini,
		IsActive: true,
	}
	_ = providerRepo.SaveProvider(context.Background(), provider)

	session := &domain.ChatSession{
		ID:    "session-1-uuid-v4-like-length-36--",
		Title: "Project Setup",
	}
	_ = sessionRepo.CreateSession(context.Background(), session)

	messages := []*domain.Message{
		{
			ID:        "msg-1-uuid-v4-like-length-36------",
			SessionID: session.ID,
			Sender:    domain.SenderUser,
			Content:   "Let's write a Go backend",
		},
		{
			ID:        "msg-2-uuid-v4-like-length-36------",
			SessionID: session.ID,
			Sender:    domain.SenderAgent,
			Content:   "Sure! We can use Go 1.26.",
		},
	}

	llmClient.Decisions = []*usecase.LLMDecision{
		{
			Type:  usecase.DecisionFinalizeResponse,
			Token: "Decided to build a Go backend with Go version 1.26.",
		},
	}

	uc := usecase.NewArchiveChatSessionUseCase(sessionRepo, providerRepo, llmClient, ragRepo)

	req := usecase.ArchiveRequest{
		Session:         session,
		Messages:        messages,
		MaxHistoryLimit: 5,
	}

	err := uc.Execute(context.Background(), req)
	if err != nil {
		t.Fatalf("expected no error, got %v", err)
	}

	// Verify that RAG has indexed the summary
	results, err := ragRepo.Search(context.Background(), "Go backend", 1)
	if err != nil {
		t.Fatalf("failed to search RAG: %v", err)
	}
	if len(results) != 1 {
		t.Fatalf("expected 1 result in RAG, got %d", len(results))
	}
	if results[0].Chunk.Content != "Decided to build a Go backend with Go version 1.26." {
		t.Errorf("expected RAG summary chunk, got %q", results[0].Chunk.Content)
	}
	if results[0].Chunk.DocumentName != "session_summary:session-1-uuid-v4-like-length-36--" {
		t.Errorf("unexpected document name: %q", results[0].Chunk.DocumentName)
	}
}

func TestArchiveChatSession_ExistingSessionWithPersistedMessages(t *testing.T) {
	// Mirrors the ArchiveSession RPC: the handler loads the session and its messages from the
	// repository and passes them back to the use case.
	ctx := context.Background()
	repo := NewMockSessionRepository()
	session := &domain.ChatSession{ID: "session-archive-uuid-v4-length-36-", Title: "Persisted", CreatedAt: time.Now()}
	_ = repo.CreateSession(ctx, session)
	persisted := []*domain.Message{
		{ID: "msg-a-uuid-v4-like-length-36------", SessionID: session.ID, Sender: domain.SenderUser, Content: "Hello"},
		{ID: "msg-b-uuid-v4-like-length-36------", SessionID: session.ID, Sender: domain.SenderAgent, Content: "Hi"},
	}
	for _, m := range persisted {
		if err := repo.SaveMessage(ctx, m); err != nil {
			t.Fatalf("seed: %v", err)
		}
	}
	unsaved := &domain.Message{ID: "msg-c-uuid-v4-like-length-36------", SessionID: session.ID, Sender: domain.SenderUser, Content: "Bye"}

	providerRepo := NewMockLLMProviderRepository()
	_ = providerRepo.SaveProvider(ctx, &domain.LLMProviderConfig{ID: "prov-1", Provider: domain.ProviderGemini, IsActive: true})
	llmClient := &MockLLMClient{Decisions: []*usecase.LLMDecision{{Type: usecase.DecisionFinalizeResponse, Token: "summary"}}}
	ragRepo := NewMockRAGRepository()

	uc := usecase.NewArchiveChatSessionUseCase(repo, providerRepo, llmClient, ragRepo)
	err := uc.Execute(ctx, usecase.ArchiveRequest{
		Session:  session,
		Messages: append(append([]*domain.Message{}, persisted...), unsaved),
	})
	if err != nil {
		t.Fatalf("expected archiving a session with persisted messages to succeed, got %v", err)
	}

	msgs, _ := repo.GetSessionMessages(ctx, session.ID)
	if len(msgs) != 3 {
		t.Errorf("expected persisted messages kept once plus the new one (3), got %d", len(msgs))
	}
	if len(ragRepo.Chunks) != 1 || ragRepo.Chunks[0].DocumentName != "session_summary:"+session.ID {
		t.Errorf("expected the session summary to be indexed, got %+v", ragRepo.Chunks)
	}
}

func TestArchiveChatSession_SummarizationBoundsOversizedHistory(t *testing.T) {
	ctx := context.Background()
	repo := NewMockSessionRepository()
	session := &domain.ChatSession{ID: "session-huge-uuid-v4-like-length-36-", Title: "Long Session", CreatedAt: time.Now()}
	_ = repo.CreateSession(ctx, session)

	var messages []*domain.Message
	for i := range 50 {
		messages = append(messages,
			&domain.Message{
				ID:        fmt.Sprintf("msg-u-%02d-uuid-v4-like-length-36---", i),
				SessionID: session.ID,
				Sender:    domain.SenderUser,
				Content:   fmt.Sprintf("Question %d: %s", i, strings.Repeat("Q", 1000)),
			},
			&domain.Message{
				ID:        fmt.Sprintf("msg-t-%02d-uuid-v4-like-length-36---", i),
				SessionID: session.ID,
				Sender:    domain.SenderTool,
				Content:   strings.Repeat("T", 5000),
			},
			&domain.Message{
				ID:        fmt.Sprintf("msg-a-%02d-uuid-v4-like-length-36---", i),
				SessionID: session.ID,
				Sender:    domain.SenderAgent,
				Content:   fmt.Sprintf("Answer %d: %s", i, strings.Repeat("A", 1000)),
			},
		)
	}

	providerRepo := NewMockLLMProviderRepository()
	_ = providerRepo.SaveProvider(ctx, &domain.LLMProviderConfig{ID: "prov-1", Provider: domain.ProviderGemini, IsActive: true})

	var capturedPrompt string
	llmClient := &MockLLMClient{
		GenerateFunc: func(ctx context.Context, provider *domain.LLMProviderConfig, modelName string, systemInstruction string, history []*domain.Message, tools []domain.ToolDefinition, onToken usecase.TokenStreamFunc) (*usecase.LLMDecision, error) {
			if len(history) > 0 {
				capturedPrompt = history[0].Content
			}
			return &usecase.LLMDecision{Type: usecase.DecisionFinalizeResponse, Token: "summary"}, nil
		},
	}
	ragRepo := NewMockRAGRepository()

	uc := usecase.NewArchiveChatSessionUseCase(repo, providerRepo, llmClient, ragRepo)
	if err := uc.Execute(ctx, usecase.ArchiveRequest{Session: session, Messages: messages}); err != nil {
		t.Fatalf("Execute: %v", err)
	}

	// Raw messages exceed 350,000 chars (~87,500 tokens). Sanitized summary input must be bounded.
	maxExpectedTokens := usecase.DefaultContextPolicy().MaxHistoryTokens + 1000
	actualTokens := domain.CalculateEstimatedTokens(capturedPrompt)
	if actualTokens > maxExpectedTokens {
		t.Errorf("expected archive summary prompt tokens <= %d, got %d (len=%d)", maxExpectedTokens, actualTokens, len(capturedPrompt))
	}
}
