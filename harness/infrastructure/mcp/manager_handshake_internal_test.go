// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp

import (
	"context"
	"testing"
	"time"

	"github.com/devherik/jun-harness/core/domain"
)

func TestServerManager_HandshakeHasItsOwnTimeout(t *testing.T) {
	m := NewServerManager(nil)
	m.handshakeTimeout = 300 * time.Millisecond
	server := &domain.MCPServer{Name: "silent", Transport: domain.TransportStdio, ExecutionPath: "sleep", Args: []string{"30"}, IsActive: true, TrustStatus: domain.TrustTrusted}
	t.Cleanup(func() { _ = m.StopServer(context.Background(), "silent") })

	start := time.Now()
	// No deadline from the caller (like the boot sync used to have none): only the manager's own
	// handshake timeout can stop StartServer from waiting forever on a silent server.
	err := m.StartServer(context.Background(), server)

	if elapsed := time.Since(start); elapsed > 3*time.Second {
		t.Fatalf("StartServer waited %v on a server that never answers the handshake", elapsed)
	}
	if err == nil {
		t.Fatal("expected StartServer to return an error when handshake times out")
	}
	m.mu.RLock()
	_, running := m.clients[server.Name]
	m.mu.RUnlock()
	if running {
		t.Fatal("server whose handshake timed out must not be retained in clients map")
	}
}
