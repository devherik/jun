// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"sync"
	"testing"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

type blockingLLMClient struct {
	started chan struct{}
	release chan struct{}
	token   string
}

func (m *blockingLLMClient) Generate(
	ctx context.Context,
	provider *domain.LLMProviderConfig,
	modelName string,
	systemInstruction string,
	history []*domain.Message,
	tools []domain.ToolDefinition,
	onToken usecase.TokenStreamFunc,
) (*usecase.LLMDecision, error) {
	if m.started != nil {
		select {
		case m.started <- struct{}{}:
		default:
		}
	}
	if m.release != nil {
		select {
		case <-m.release:
		case <-ctx.Done():
			return nil, ctx.Err()
		}
	}
	if onToken != nil {
		onToken(m.token)
	}
	return &usecase.LLMDecision{
		Type:  usecase.DecisionFinalizeResponse,
		Token: m.token,
	}, nil
}

// TestWorkflow_RejectsConcurrentExecutionOnSameSession proves that two workflows cannot run
// simultaneously on the same session, preventing interleaved/corrupted history.
func TestWorkflow_RejectsConcurrentExecutionOnSameSession(t *testing.T) {
	ctx := context.Background()
	sessionRepo := NewMockSessionRepository()
	providerRepo := NewMockLLMProviderRepository()
	_ = providerRepo.SaveProvider(ctx, &domain.LLMProviderConfig{ID: "prov-1", Provider: domain.ProviderGemini, IsActive: true})
	_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "sess-concur-1", Title: "Session 1"})

	blockingClient := &blockingLLMClient{
		started: make(chan struct{}, 1),
		release: make(chan struct{}),
		token:   "first run done",
	}

	uc, err := usecase.NewExecuteAgentWorkflowUseCase(usecase.WorkflowDeps{
		Sessions:  sessionRepo,
		Providers: providerRepo,
		Telemetry: NewMockTelemetryRepository(),
		LLM:       blockingClient,
	})
	if err != nil {
		t.Fatalf("NewExecuteAgentWorkflowUseCase: %v", err)
	}

	// 1. Launch first workflow in a goroutine
	firstErrCh := make(chan error, 1)
	go func() {
		firstErrCh <- uc.Execute(ctx, usecase.ExecuteWorkflowRequest{
			SessionID:     "sess-concur-1",
			UserPrompt:    "prompt 1",
			Stream:        &MockWorkflowEventStream{},
			Agent:         &domain.Agent{ID: "a1", Name: "Agent"},
			ContextPolicy: &usecase.ContextPolicy{MinToolPacingDurationMs: -1},
		})
	}()

	// Wait for the first workflow to begin executing and enter the LLM call
	select {
	case <-blockingClient.started:
	case <-time.After(2 * time.Second):
		t.Fatal("timed out waiting for first workflow to start")
	}

	// 2. Attempt second concurrent workflow on the SAME session: must fail immediately with ErrSessionBusy
	stream2 := &MockWorkflowEventStream{}
	err2 := uc.Execute(ctx, usecase.ExecuteWorkflowRequest{
		SessionID:     "sess-concur-1",
		UserPrompt:    "prompt 2 while 1 is running",
		Stream:        stream2,
		Agent:         &domain.Agent{ID: "a1", Name: "Agent"},
		ContextPolicy: &usecase.ContextPolicy{MinToolPacingDurationMs: -1},
	})

	if !errors.Is(err2, usecase.ErrSessionBusy) {
		t.Fatalf("expected ErrSessionBusy for concurrent execution on same session, got: %v", err2)
	}

	// 3. Release first workflow and verify it completes cleanly
	close(blockingClient.release)
	select {
	case err1 := <-firstErrCh:
		if err1 != nil {
			t.Fatalf("first workflow failed: %v", err1)
		}
	case <-time.After(2 * time.Second):
		t.Fatal("timed out waiting for first workflow to complete")
	}

	// 4. Once the first workflow is finished, a subsequent execution on the session must succeed
	stream3 := &MockWorkflowEventStream{}
	err3 := uc.Execute(ctx, usecase.ExecuteWorkflowRequest{
		SessionID:     "sess-concur-1",
		UserPrompt:    "prompt 3 after 1 finished",
		Stream:        stream3,
		Agent:         &domain.Agent{ID: "a1", Name: "Agent"},
		ContextPolicy: &usecase.ContextPolicy{MinToolPacingDurationMs: -1},
	})
	if err3 != nil {
		t.Fatalf("subsequent workflow after release failed: %v", err3)
	}
}

// TestWorkflow_AllowsConcurrentExecutionOnDifferentSessions proves that locking is per-session
// and distinct sessions do not block each other.
func TestWorkflow_AllowsConcurrentExecutionOnDifferentSessions(t *testing.T) {
	ctx := context.Background()
	sessionRepo := NewMockSessionRepository()
	providerRepo := NewMockLLMProviderRepository()
	_ = providerRepo.SaveProvider(ctx, &domain.LLMProviderConfig{ID: "prov-1", Provider: domain.ProviderGemini, IsActive: true})
	_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "sess-diff-A", Title: "Session A"})
	_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "sess-diff-B", Title: "Session B"})

	blockingClientA := &blockingLLMClient{
		started: make(chan struct{}, 1),
		release: make(chan struct{}),
		token:   "session A response",
	}

	uc, err := usecase.NewExecuteAgentWorkflowUseCase(usecase.WorkflowDeps{
		Sessions:  sessionRepo,
		Providers: providerRepo,
		Telemetry: NewMockTelemetryRepository(),
		LLM:       blockingClientA,
	})
	if err != nil {
		t.Fatalf("NewExecuteAgentWorkflowUseCase: %v", err)
	}

	// Start workflow on Session A
	errChA := make(chan error, 1)
	go func() {
		errChA <- uc.Execute(ctx, usecase.ExecuteWorkflowRequest{
			SessionID:     "sess-diff-A",
			UserPrompt:    "prompt on A",
			Stream:        &MockWorkflowEventStream{},
			Agent:         &domain.Agent{ID: "a1", Name: "Agent"},
			ContextPolicy: &usecase.ContextPolicy{MinToolPacingDurationMs: -1},
		})
	}()

	select {
	case <-blockingClientA.started:
	case <-time.After(2 * time.Second):
		t.Fatal("timed out waiting for session A workflow to start")
	}

	// While Session A is blocked, a separate client for Session B completes without waiting on A
	// We can run Session B by temporarily releasing or using a second interactor or allowing LLM to distinguish
	// But since LLM is shared on uc, let's verify Session B can attempt and if LLM was non-blocking for B it would succeed.
	// We will prove that Session B does NOT get ErrSessionBusy!
	// It enters the LLM call (or waits on LLM, but NOT ErrSessionBusy).
	ctxB, cancelB := context.WithTimeout(ctx, 100*time.Millisecond)
	defer cancelB()
	errB := uc.Execute(ctxB, usecase.ExecuteWorkflowRequest{
		SessionID:     "sess-diff-B",
		UserPrompt:    "prompt on B",
		Stream:        &MockWorkflowEventStream{},
		Agent:         &domain.Agent{ID: "a1", Name: "Agent"},
		ContextPolicy: &usecase.ContextPolicy{MinToolPacingDurationMs: -1},
	})

	if errors.Is(errB, usecase.ErrSessionBusy) {
		t.Fatalf("Session B should not be rejected with ErrSessionBusy when Session A is running; got %v", errB)
	}

	close(blockingClientA.release)
	if errA := <-errChA; errA != nil {
		t.Fatalf("session A failed: %v", errA)
	}
}

// TestWorkflow_ParallelContentionNoRace verifies that 50 concurrent goroutines competing for
// the same session either execute or get ErrSessionBusy without panicking or creating data races.
func TestWorkflow_ParallelContentionNoRace(t *testing.T) {
	ctx := context.Background()
	sessionRepo := NewMockSessionRepository()
	providerRepo := NewMockLLMProviderRepository()
	_ = providerRepo.SaveProvider(ctx, &domain.LLMProviderConfig{ID: "prov-1", Provider: domain.ProviderGemini, IsActive: true})
	_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: "sess-contention", Title: "Contention"})

	uc, err := usecase.NewExecuteAgentWorkflowUseCase(usecase.WorkflowDeps{
		Sessions:  sessionRepo,
		Providers: providerRepo,
		Telemetry: NewMockTelemetryRepository(),
		LLM: &MockLLMClient{
			Decisions: []*usecase.LLMDecision{
				{Type: usecase.DecisionFinalizeResponse, Token: "OK"},
			},
		},
	})
	if err != nil {
		t.Fatal(err)
	}

	const goroutines = 30
	var wg sync.WaitGroup
	wg.Add(goroutines)

	var busyCount, successCount int
	var countMu sync.Mutex

	for i := 0; i < goroutines; i++ {
		go func() {
			defer wg.Done()
			err := uc.Execute(ctx, usecase.ExecuteWorkflowRequest{
				SessionID:     "sess-contention",
				UserPrompt:    "parallel prompt",
				Stream:        &MockWorkflowEventStream{},
				Agent:         &domain.Agent{ID: "a", Name: "A"},
				ContextPolicy: &usecase.ContextPolicy{MinToolPacingDurationMs: -1},
			})
			countMu.Lock()
			if errors.Is(err, usecase.ErrSessionBusy) {
				busyCount++
			} else if err == nil {
				successCount++
			}
			countMu.Unlock()
		}()
	}

	wg.Wait()

	if successCount < 1 {
		t.Errorf("expected at least 1 successful execution, got %d", successCount)
	}
	if busyCount+successCount != goroutines {
		t.Errorf("expected all requests to either succeed or return ErrSessionBusy, got success=%d busy=%d total=%d", successCount, busyCount, goroutines)
	}
	if locksLeft := uc.ActiveSessionLocksCount(); locksLeft != 0 {
		t.Errorf("expected 0 active session locks after completion (pruning leak), got %d", locksLeft)
	}
}
