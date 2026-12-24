// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp_test

import (
	"context"
	"encoding/json"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/devherik/jun-harness/infrastructure/mcp"
)

func startLifecycleClient(t *testing.T) *mcp.StdioClient {
	t.Helper()
	client := mcp.NewStdioClient(lifecycleServer(buildLifecycleMockServer(t)))
	if err := client.Start(context.Background()); err != nil {
		t.Fatalf("start: %v", err)
	}
	t.Cleanup(func() { _ = client.Stop(context.Background()) })
	return client
}

func TestStdioClient_ResponsesLargerThan64KB(t *testing.T) {
	client := startLifecycleClient(t)
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()

	res, err := client.Execute(ctx, "big", `{}`)
	if err != nil {
		t.Fatalf("expected a 1 MB response to be read, got %v", err)
	}
	if len(res.Content) != 1<<20 {
		t.Errorf("expected 1 MB of content, got %d bytes", len(res.Content))
	}

	// The reader must survive: a later call still works.
	if res, err := client.Execute(ctx, "ping", `{}`); err != nil || res.Content != "pong" {
		t.Fatalf("expected the client to keep working after a large response, got %v / %v", res, err)
	}
}

func TestStdioClient_ConcurrentLargePayloadsBothWaysDoNotDeadlock(t *testing.T) {
	client := startLifecycleClient(t)
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()

	// Large requests and large responses in flight at once fill both pipe buffers: a writer that
	// holds the lock the reader needs can then deadlock against a server blocked on its stdout.
	payload := strings.Repeat("y", 512*1024)
	args, _ := json.Marshal(map[string]string{"payload": payload})

	var wg sync.WaitGroup
	errs := make(chan error, 16)
	for i := 0; i < 16; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			res, err := client.Execute(ctx, "echo", string(args))
			if err != nil {
				errs <- err
				return
			}
			if len(res.Content) != len(payload) {
				errs <- &sizeError{got: len(res.Content)}
			}
		}()
	}
	wg.Wait()
	close(errs)
	for err := range errs {
		t.Errorf("concurrent echo failed: %v", err)
	}
}

type sizeError struct{ got int }

func (e *sizeError) Error() string { return "unexpected echo size" }
