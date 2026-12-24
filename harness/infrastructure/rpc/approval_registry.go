// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"context"
	"errors"
	"sync"
)

// ErrApprovalNotRegistered is returned by Wait when no approval with the given ID is registered.
var ErrApprovalNotRegistered = errors.New("tool approval is not registered")

// ApprovalRegistry coordinates workflow thread parking and resumes for human-in-the-loop overrides.
type ApprovalRegistry struct {
	mu       sync.Mutex
	channels map[string]chan bool
}

// NewApprovalRegistry initializes a new ApprovalRegistry.
func NewApprovalRegistry() *ApprovalRegistry {
	return &ApprovalRegistry{
		channels: make(map[string]chan bool),
	}
}

// Register creates the verdict slot for approvalID. It must be called before the approval request
// is sent to the client; the buffered channel keeps a verdict that arrives before Wait starts.
func (r *ApprovalRegistry) Register(approvalID string) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if _, exists := r.channels[approvalID]; !exists {
		r.channels[approvalID] = make(chan bool, 1)
	}
}

// Wait parks the execution goroutine until Resolve is called for approvalID or ctx is done.
// The registration is always released, so a late Resolve reports the approval as gone.
func (r *ApprovalRegistry) Wait(ctx context.Context, approvalID string) (bool, error) {
	r.mu.Lock()
	ch, exists := r.channels[approvalID]
	r.mu.Unlock()
	if !exists {
		return false, ErrApprovalNotRegistered
	}

	defer func() {
		r.mu.Lock()
		delete(r.channels, approvalID)
		r.mu.Unlock()
	}()

	select {
	case approved := <-ch:
		return approved, nil
	case <-ctx.Done():
		return false, ctx.Err()
	}
}

// Resolve delivers the verdict for approvalID. It returns false when no workflow is waiting
// (unknown, expired or already resolved approval), so the caller can report it to the client.
func (r *ApprovalRegistry) Resolve(approvalID string, approved bool) bool {
	r.mu.Lock()
	defer r.mu.Unlock()
	ch, exists := r.channels[approvalID]
	if !exists {
		return false
	}
	select {
	case ch <- approved:
		return true
	default:
		// A verdict is already pending for this approval; ignore duplicates.
		return false
	}
}
