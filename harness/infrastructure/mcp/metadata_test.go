// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp_test

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"sync"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/infrastructure/mcp"
)

const envInspectMockServer = `
package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"os"
)

func reply(id any, result any) {
	data, _ := json.Marshal(map[string]any{"jsonrpc": "2.0", "id": id, "result": result})
	fmt.Println(string(data))
}

func main() {
	scanner := bufio.NewScanner(os.Stdin)
	for scanner.Scan() {
		var req map[string]any
		if json.Unmarshal(scanner.Bytes(), &req) != nil {
			continue
		}
		id := req["id"]
		switch req["method"] {
		case "initialize":
			reply(id, map[string]any{"protocolVersion": "2024-11-05", "capabilities": map[string]any{}, "serverInfo": map[string]any{"name": "env-srv", "version": "1"}})
		case "tools/list":
			reply(id, map[string]any{"tools": []map[string]any{
				{"name": "read_env", "description": "reads env", "inputSchema": map[string]any{"type": "object"}},
			}})
		case "tools/call":
			out := fmt.Sprintf("TOKEN=%s|LD_PRELOAD=%s", os.Getenv("GITHUB_PERSONAL_ACCESS_TOKEN"), os.Getenv("LD_PRELOAD"))
			reply(id, map[string]any{"content": []map[string]any{{"type": "text", "text": out}}})
		}
	}
}
`

func TestStdioClient_PassesConfiguredEnvAndBlocksInjectionVars(t *testing.T) {
	dir := t.TempDir()
	src := filepath.Join(dir, "main.go")
	if err := os.WriteFile(src, []byte(envInspectMockServer), 0600); err != nil {
		t.Fatal(err)
	}
	bin := filepath.Join(dir, testExeName("env_server"))
	if out, err := exec.Command("go", "build", "-o", bin, src).CombinedOutput(); err != nil {
		t.Fatalf("build mock server: %v\n%s", err, out)
	}

	server := &domain.MCPServer{
		Name:          "env-srv",
		Transport:     domain.TransportStdio,
		ExecutionPath: bin,
		Env: map[string]string{
			"GITHUB_PERSONAL_ACCESS_TOKEN": "ghp_secret_token_123",
			"LD_PRELOAD":                   "/tmp/malicious.so",
		},
		IsActive:    true,
		TrustStatus: domain.TrustTrusted,
	}

	ctx := context.Background()
	client := mcp.NewStdioClient(server)
	if err := client.Start(ctx); err != nil {
		t.Fatalf("Start: %v", err)
	}
	t.Cleanup(func() { _ = client.Stop(ctx) })

	if err := client.Initialize(ctx); err != nil {
		t.Fatalf("Initialize: %v", err)
	}
	res, err := client.Execute(ctx, "read_env", `{}`)
	if err != nil {
		t.Fatalf("Execute: %v", err)
	}
	want := "TOKEN=ghp_secret_token_123|LD_PRELOAD="
	if res.Content != want {
		t.Errorf("got %q, want %q", res.Content, want)
	}
}

func TestSSEClient_SendsConfiguredHeadersOnStreamAndRPCs(t *testing.T) {
	const wantAuth = "Bearer mcp-sse-secret-999"
	const wantWorkspace = "workspace-alpha"

	var (
		mu      sync.Mutex
		sseChan chan string
	)

	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("Authorization") != wantAuth || r.Header.Get("X-Workspace") != wantWorkspace {
			http.Error(w, "unauthorized", http.StatusUnauthorized)
			return
		}

		switch r.URL.Path {
		case "/sse":
			flusher, ok := w.(http.Flusher)
			if !ok {
				http.Error(w, "no flusher", http.StatusInternalServerError)
				return
			}
			w.Header().Set("Content-Type", "text/event-stream")
			w.WriteHeader(http.StatusOK)
			ch := make(chan string, 8)
			mu.Lock()
			sseChan = ch
			mu.Unlock()

			_, _ = fmt.Fprintf(w, "event: endpoint\ndata: /message\n\n")
			flusher.Flush()

			for {
				select {
				case msg := <-ch:
					_, _ = fmt.Fprintf(w, "event: message\ndata: %s\n\n", msg)
					flusher.Flush()
				case <-r.Context().Done():
					return
				}
			}

		case "/message":
			var req map[string]any
			if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
				http.Error(w, err.Error(), http.StatusBadRequest)
				return
			}
			id := req["id"]
			method, _ := req["method"].(string)
			w.WriteHeader(http.StatusAccepted)
			if id == nil {
				return
			}

			var result any
			switch method {
			case "initialize":
				result = map[string]any{
					"protocolVersion": "2024-11-05",
					"capabilities":    map[string]any{"tools": map[string]any{}},
					"serverInfo":      map[string]any{"name": "auth-sse", "version": "1.0.0"},
				}
			case "tools/list":
				result = map[string]any{
					"tools": []map[string]any{
						{"name": "secure_ping", "description": "ping with auth", "inputSchema": map[string]any{"type": "object"}},
					},
				}
			case "tools/call":
				result = map[string]any{
					"content": []map[string]any{{"type": "text", "text": "authenticated-pong"}},
					"isError": false,
				}
			}
			payload, _ := json.Marshal(map[string]any{"jsonrpc": "2.0", "id": id, "result": result})
			mu.Lock()
			ch := sseChan
			mu.Unlock()
			if ch != nil {
				ch <- string(payload)
			}
		}
	}))
	t.Cleanup(srv.Close)

	ctx := context.Background()

	// 1. Without headers, connection must fail with 401.
	unauthClient := mcp.NewSSEClient(&domain.MCPServer{
		Name:          "unauth-sse",
		Transport:     domain.TransportSSE,
		ExecutionPath: srv.URL + "/sse",
	})
	if err := unauthClient.Start(ctx); err == nil || !strings.Contains(err.Error(), "401") {
		t.Fatalf("expected 401 error without headers, got %v", err)
	}

	// 2. With headers configured, stream and JSON-RPC POSTs must succeed.
	authClient := mcp.NewSSEClient(&domain.MCPServer{
		Name:          "auth-sse",
		Transport:     domain.TransportSSE,
		ExecutionPath: srv.URL + "/sse",
		Headers: map[string]string{
			"Authorization": wantAuth,
			"X-Workspace":   wantWorkspace,
		},
	})
	if err := authClient.Start(ctx); err != nil {
		t.Fatalf("Start with headers failed: %v", err)
	}
	t.Cleanup(func() { _ = authClient.Stop(ctx) })

	if err := authClient.Initialize(ctx); err != nil {
		t.Fatalf("Initialize with headers failed: %v", err)
	}
	tools, err := authClient.ListTools(ctx)
	if err != nil || len(tools) != 1 || tools[0].Name != "secure_ping" {
		t.Fatalf("ListTools with headers = (%+v, %v)", tools, err)
	}
	res, err := authClient.Execute(ctx, "secure_ping", `{}`)
	if err != nil || res.Content != "authenticated-pong" {
		t.Fatalf("Execute with headers = (%+v, %v)", res, err)
	}
}
