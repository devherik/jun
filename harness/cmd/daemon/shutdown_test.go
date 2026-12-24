// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package main

import (
	"io"
	"log/slog"
	"os"
	"path/filepath"
	"testing"
	"time"
)

// blockingServer mimics GracefulStop waiting on an RPC that never finishes (e.g. a workflow
// parked on a tool approval) until Stop force-closes the connections.
type blockingServer struct {
	release     chan struct{}
	stopCalled  bool
	gracefulRet bool
}

func (s *blockingServer) GracefulStop() { <-s.release; s.gracefulRet = true }
func (s *blockingServer) Stop()         { s.stopCalled = true; close(s.release) }

func TestShutdownGRPC_FallsBackToStopAfterTimeout(t *testing.T) {
	server := &blockingServer{release: make(chan struct{})}
	logger := slog.New(slog.NewTextHandler(io.Discard, nil))

	start := time.Now()
	shutdownGRPC(server, 100*time.Millisecond, logger)

	if elapsed := time.Since(start); elapsed > 2*time.Second {
		t.Fatalf("shutdown waited %v; GracefulStop must be bounded", elapsed)
	}
	if !server.stopCalled || !server.gracefulRet {
		t.Errorf("expected Stop to force GracefulStop to return (stop=%v graceful=%v)", server.stopCalled, server.gracefulRet)
	}
}

func TestRemoveAuthToken_OnlyRemovesItsOwnToken(t *testing.T) {
	logger := slog.New(slog.NewTextHandler(io.Discard, nil))
	path := filepath.Join(t.TempDir(), ".jun_daemon_token")

	if err := os.WriteFile(path, []byte("another-daemon-token"), 0600); err != nil {
		t.Fatal(err)
	}
	removeAuthToken(path, "my-token", logger)
	if _, err := os.Stat(path); err != nil {
		t.Fatalf("a token written by another daemon must be left alone: %v", err)
	}

	if err := os.WriteFile(path, []byte("my-token"), 0600); err != nil {
		t.Fatal(err)
	}
	removeAuthToken(path, "my-token", logger)
	if _, err := os.Stat(path); !os.IsNotExist(err) {
		t.Errorf("expected this daemon's token file to be removed, stat err = %v", err)
	}
}
