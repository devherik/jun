// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp_test

import (
	"context"
	"sync"
	"testing"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/infrastructure/mcp"
)

// silentServer never answers the MCP handshake (sleep ignores its stdin).
func silentServer(name string) *domain.MCPServer {
	return &domain.MCPServer{Name: name, Transport: domain.TransportStdio, ExecutionPath: "sleep", Args: []string{"30"}, IsActive: true, TrustStatus: domain.TrustTrusted}
}

func TestServerManager_SlowHandshakeDoesNotBlockOtherCalls(t *testing.T) {
	manager := mcp.NewServerManager(nil)
	t.Cleanup(func() { _ = manager.StopServer(context.Background(), "silent") })

	startCtx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	done := make(chan struct{})
	go func() {
		defer close(done)
		_ = manager.StartServer(startCtx, silentServer("silent"))
	}()
	time.Sleep(200 * time.Millisecond) // the handshake is now waiting on a server that never answers

	for name, call := range map[string]func(){
		"GetRunningServers": func() { _, _ = manager.GetRunningServers(context.Background()) },
		"ListActiveTools":   func() { _, _ = manager.ListActiveTools(context.Background()) },
		"GetServerTools":    func() { _, _ = manager.GetServerTools(context.Background(), "other") },
	} {
		start := time.Now()
		call()
		if elapsed := time.Since(start); elapsed > 500*time.Millisecond {
			t.Errorf("%s blocked for %v behind another server's handshake", name, elapsed)
		}
	}
	<-done
}

func TestServerManager_ConcurrentStartsRegisterOneClient(t *testing.T) {
	server := lifecycleServer(buildLifecycleMockServer(t))
	manager := mcp.NewServerManager(nil)
	ctx := context.Background()
	t.Cleanup(func() { _ = manager.StopServer(ctx, server.Name) })

	var wg sync.WaitGroup
	for i := 0; i < 5; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			s := *server
			if err := manager.StartServer(ctx, &s); err != nil {
				t.Errorf("StartServer: %v", err)
			}
		}()
	}
	wg.Wait()

	running, _ := manager.GetRunningServers(ctx)
	if len(running) != 1 {
		t.Fatalf("expected exactly one registered client, got %v", running)
	}
	if res, err := manager.ExecuteTool(ctx, server.Name, "ping", `{}`); err != nil || res.Content != "pong" {
		t.Fatalf("expected the single client to work, got %v / %v", res, err)
	}
}
