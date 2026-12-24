// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc_test

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/devherik/jun/harness/infrastructure/rpc"
)

func TestApprovalRegistry_VerdictBeforeWaitIsNotLost(t *testing.T) {
	registry := rpc.NewApprovalRegistry()
	registry.Register("a1")

	// The client may answer before the workflow goroutine reaches Wait.
	if !registry.Resolve("a1", true) {
		t.Fatal("expected Resolve to deliver the verdict to the registered approval")
	}

	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	approved, err := registry.Wait(ctx, "a1")
	if err != nil || !approved {
		t.Fatalf("expected approved verdict, got approved=%v err=%v", approved, err)
	}
}

func TestApprovalRegistry_WaitReturnsOnContextCancel(t *testing.T) {
	registry := rpc.NewApprovalRegistry()
	registry.Register("a1")

	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan error, 1)
	go func() {
		_, err := registry.Wait(ctx, "a1")
		done <- err
	}()

	cancel() // client disconnected
	select {
	case err := <-done:
		if !errors.Is(err, context.Canceled) {
			t.Fatalf("expected context.Canceled, got %v", err)
		}
	case <-time.After(2 * time.Second):
		t.Fatal("Wait did not return after context cancellation (goroutine leak)")
	}

	// The registration is released: a late verdict is reported as undeliverable.
	if registry.Resolve("a1", true) {
		t.Error("expected Resolve to fail after the waiter gave up")
	}
}

func TestApprovalRegistry_WaitWithoutRegister(t *testing.T) {
	registry := rpc.NewApprovalRegistry()

	_, err := registry.Wait(context.Background(), "unknown")
	if !errors.Is(err, rpc.ErrApprovalNotRegistered) {
		t.Fatalf("expected ErrApprovalNotRegistered, got %v", err)
	}
	if registry.Resolve("unknown", true) {
		t.Error("expected Resolve on unknown approval to return false")
	}
}

func TestApprovalRegistry_DuplicateResolveIsIgnored(t *testing.T) {
	registry := rpc.NewApprovalRegistry()
	registry.Register("a1")

	if !registry.Resolve("a1", false) {
		t.Fatal("expected first Resolve to be delivered")
	}
	if registry.Resolve("a1", true) {
		t.Error("expected duplicate Resolve to be rejected")
	}

	approved, err := registry.Wait(context.Background(), "a1")
	if err != nil || approved {
		t.Fatalf("expected the first verdict (rejected) to win, got approved=%v err=%v", approved, err)
	}
}
