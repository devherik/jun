// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase

import (
	"context"
	"errors"
	"fmt"
	"slices"
	"strings"

	"github.com/devherik/jun-harness/core/domain"
)

// ArchiveRequest represents the request payload to archive a session.
type ArchiveRequest struct {
	Session         *domain.ChatSession
	Messages        []*domain.Message
	MaxHistoryLimit int // Limit of sessions to keep in warm lookup
}

type ArchiveChatSessionUseCase struct {
	sessionRepo  SessionRepository
	providerRepo LLMProviderRepository
	llmClient    LLMClient
	ragRepo      RAGRepository
}

func NewArchiveChatSessionUseCase(
	sessionRepo SessionRepository,
	providerRepo LLMProviderRepository,
	llmClient LLMClient,
	ragRepo RAGRepository,
) *ArchiveChatSessionUseCase {
	return &ArchiveChatSessionUseCase{
		sessionRepo:  sessionRepo,
		providerRepo: providerRepo,
		llmClient:    llmClient,
		ragRepo:      ragRepo,
	}
}

func (uc *ArchiveChatSessionUseCase) Execute(ctx context.Context, req ArchiveRequest) error {
	// 1. Persist the session
	_, err := uc.sessionRepo.GetSession(ctx, req.Session.ID)
	if err != nil {
		if errors.Is(err, domain.ErrSessionNotFound) {
			// Session does not exist yet, create it
			if err := uc.sessionRepo.CreateSession(ctx, req.Session); err != nil {
				return err
			}
		} else {
			// Return other unexpected errors (e.g., database connection errors)
			return err
		}
	}

	// 2. Persist messages not stored yet. Messages are immutable, so an ID that already exists is
	// skipped rather than re-inserted (the ArchiveSession RPC passes back the stored history).
	stored, err := uc.sessionRepo.GetSessionMessages(ctx, req.Session.ID)
	if err != nil {
		return err
	}
	storedIDs := make(map[string]bool, len(stored))
	for _, msg := range stored {
		storedIDs[msg.ID] = true
	}
	for _, msg := range req.Messages {
		if storedIDs[msg.ID] {
			continue
		}
		if err := uc.sessionRepo.SaveMessage(ctx, msg); err != nil {
			return err
		}
		storedIDs[msg.ID] = true
	}

	// 3. Generate and Index Session Summary to RAG
	if uc.providerRepo != nil && uc.llmClient != nil && uc.ragRepo != nil {
		provider, err := uc.providerRepo.GetActiveProvider(ctx)
		if err == nil && provider != nil {
			var sb strings.Builder
			sb.WriteString(fmt.Sprintf("Session Title: %s\n", req.Session.Title))
			if req.Session.SystemPromptOverride != "" {
				sb.WriteString(fmt.Sprintf("System Prompt Override: %s\n", req.Session.SystemPromptOverride))
			}
			sb.WriteString("Conversation History:\n")
			boundedMessages := SanitizeHistoryForLLM(req.Messages, DefaultContextPolicy())
			for _, msg := range boundedMessages {
				sb.WriteString(fmt.Sprintf("- %s: %s\n", msg.Sender, msg.Content))
			}

			historyMsg := &domain.Message{
				ID:        "temp-history-msg",
				SessionID: req.Session.ID,
				Sender:    domain.SenderUser,
				Content:   sb.String(),
			}

			systemInstruction := "Summarize the following chat conversation, highlighting key topics discussed, questions asked, decisions made, and any notable outcomes. Return ONLY the summary, keep it under 300 words. Do not include any conversational filler."

			// Generate the summary via the LLM
			decision, err := uc.llmClient.Generate(ctx, provider, "", systemInstruction, []*domain.Message{historyMsg}, nil, nil)
			if err == nil && decision != nil && decision.Token != "" {
				docName := fmt.Sprintf("session_summary:%s", req.Session.ID)
				chunks := []string{decision.Token}
				_ = uc.ragRepo.IndexDocument(ctx, docName, chunks)
			}
		}
	}

	// 4. Enforce warm lookup limits by pruning oldest sessions
	if req.MaxHistoryLimit <= 0 {
		return nil
	}

	sessions, err := uc.sessionRepo.ListSessions(ctx)
	if err != nil {
		return err
	}

	if len(sessions) > req.MaxHistoryLimit {
		// Sort by CreatedAt ascending (oldest first) using generic slices.SortFunc and Compare
		slices.SortFunc(sessions, func(a, b *domain.ChatSession) int {
			return a.CreatedAt.Compare(b.CreatedAt)
		})

		excess := len(sessions) - req.MaxHistoryLimit
		for i := 0; i < excess; i++ {
			if err := uc.sessionRepo.DeleteSession(ctx, sessions[i].ID); err != nil {
				return err
			}
		}
	}

	return nil
}
