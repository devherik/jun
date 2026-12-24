// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp_test

import (
	"context"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"testing"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/infrastructure/mcp"
)

// lifecycleMockServer answers initialize/tools/list/tools/call; the "crash" tool makes it exit,
// "big" returns a 1 MB result and "echo" returns its "payload" argument.
const lifecycleMockServer = `
package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"os"
	"strings"
)

func reply(id any, result any) {
	data, _ := json.Marshal(map[string]any{"jsonrpc": "2.0", "id": id, "result": result})
	fmt.Println(string(data))
}

func main() {
	scanner := bufio.NewScanner(os.Stdin)
	scanner.Buffer(make([]byte, 64*1024), 64<<20)
	for scanner.Scan() {
		var req map[string]any
		if json.Unmarshal(scanner.Bytes(), &req) != nil {
			continue
		}
		id := req["id"]
		switch req["method"] {
		case "initialize":
			reply(id, map[string]any{"protocolVersion": "2024-11-05", "capabilities": map[string]any{}, "serverInfo": map[string]any{"name": "lifecycle", "version": "1"}})
		case "tools/list":
			reply(id, map[string]any{"tools": []map[string]any{
				{"name": "ping", "description": "ping", "inputSchema": map[string]any{"type": "object"}},
				{"name": "crash", "description": "exit", "inputSchema": map[string]any{"type": "object"}},
			}})
		case "tools/call":
			params, _ := req["params"].(map[string]any)
			text := "pong"
			switch params["name"] {
			case "crash":
				os.Exit(3)
			case "big":
				text = strings.Repeat("x", 1<<20) // a 1 MB tool result, well past 64 KB
			case "echo":
				args, _ := params["arguments"].(map[string]any)
				text, _ = args["payload"].(string)
			}
			reply(id, map[string]any{"content": []map[string]any{{"type": "text", "text": text}}})
		}
	}
}
`

func testExeName(name string) string {
	if runtime.GOOS == "windows" {
		return name + ".exe"
	}
	return name
}

func buildLifecycleMockServer(t *testing.T) string {
	t.Helper()
	dir := t.TempDir()
	src := filepath.Join(dir, "main.go")
	if err := os.WriteFile(src, []byte(lifecycleMockServer), 0600); err != nil {
		t.Fatal(err)
	}
	bin := filepath.Join(dir, testExeName("lifecycle_server"))
	if out, err := exec.Command("go", "build", "-o", bin, src).CombinedOutput(); err != nil {
		t.Fatalf("failed to build mock server: %v\n%s", err, out)
	}
	return bin
}

func lifecycleServer(bin string) *domain.MCPServer {
	return &domain.MCPServer{
		Name:          "lifecycle",
		Transport:     domain.TransportStdio,
		ExecutionPath: bin,
		IsActive:      true,
		TrustStatus:   domain.TrustTrusted,
	}
}

func TestStdioClient_OutlivesTheStartContext(t *testing.T) {
	client := mcp.NewStdioClient(lifecycleServer(buildLifecycleMockServer(t)))

	// Mirrors the daemon boot: the sync context is cancelled right after the servers start.
	startCtx, cancel := context.WithCancel(context.Background())
	if err := client.Start(startCtx); err != nil {
		t.Fatalf("start: %v", err)
	}
	defer func() { _ = client.Stop(context.Background()) }()
	if err := client.Initialize(startCtx); err != nil {
		t.Fatalf("initialize: %v", err)
	}
	cancel()
	time.Sleep(200 * time.Millisecond) // give a context-bound process time to be killed

	res, err := client.Execute(context.Background(), "ping", `{}`)
	if err != nil {
		t.Fatalf("expected the server to survive cancellation of the start context, got %v", err)
	}
	if res.Content != "pong" {
		t.Errorf("unexpected result: %q", res.Content)
	}
	if !client.Alive() {
		t.Error("expected client to report alive")
	}
}

func TestStdioClient_ReportsExitAndReapsProcess(t *testing.T) {
	client := mcp.NewStdioClient(lifecycleServer(buildLifecycleMockServer(t)))
	ctx := context.Background()
	if err := client.Start(ctx); err != nil {
		t.Fatalf("start: %v", err)
	}

	_, _ = client.Execute(ctx, "crash", `{}`)

	deadline := time.Now().Add(3 * time.Second)
	for client.Alive() && time.Now().Before(deadline) {
		time.Sleep(20 * time.Millisecond)
	}
	if client.Alive() {
		t.Fatal("expected client to report the process exit")
	}
	select {
	case <-client.Done():
	case <-time.After(2 * time.Second):
		t.Error("expected the exited process to be reaped (no zombie)")
	}
	// Stop after a self-exit must be a no-op, not a hang.
	stopped := make(chan struct{})
	go func() { _ = client.Stop(ctx); close(stopped) }()
	select {
	case <-stopped:
	case <-time.After(2 * time.Second):
		t.Fatal("Stop hung after the process exited on its own")
	}
}

func TestServerManager_RestartsDeadStdioServer(t *testing.T) {
	server := lifecycleServer(buildLifecycleMockServer(t))
	manager := mcp.NewServerManager(&mockServerRepo{server: server})
	ctx := context.Background()

	if err := manager.StartServer(ctx, server); err != nil {
		t.Fatalf("start: %v", err)
	}
	defer func() { _ = manager.StopServer(ctx, server.Name) }()

	_, _ = manager.ExecuteTool(ctx, server.Name, "crash", `{}`)
	time.Sleep(200 * time.Millisecond)

	res, err := manager.ExecuteTool(ctx, server.Name, "ping", `{}`)
	if err != nil {
		t.Fatalf("expected the manager to restart the dead server, got %v", err)
	}
	if res.Content != "pong" {
		t.Errorf("unexpected result after restart: %q", res.Content)
	}
}
