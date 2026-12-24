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
	"slices"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/infrastructure/mcp"
)

func TestStdioClient_Execute(t *testing.T) {
	// 1. Create a temporary directory to build our mock server
	tmpDir := t.TempDir()

	mockServerGoCode := `
package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"os"
)

func main() {
	scanner := bufio.NewScanner(os.Stdin)
	for scanner.Scan() {
		line := scanner.Bytes()
		var req map[string]any
		if err := json.Unmarshal(line, &req); err != nil {
			continue
		}

		id := req["id"]
		method, _ := req["method"].(string)

		switch method {
		case "initialize":
			resp := map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"protocolVersion": "2024-11-05",
					"capabilities":    map[string]any{"tools": map[string]any{}},
					"serverInfo":       map[string]any{"name": "mock-stdio-server", "version": "1.0.0"},
				},
			}
			data, _ := json.Marshal(resp)
			fmt.Println(string(data))
		case "notifications/initialized":
			// Notification, no response
		case "tools/list":
			resp := map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"tools": []map[string]any{
						{
							"name":        "stdio_search",
							"description": "Searches stdio mock",
							"inputSchema": map[string]any{
								"type": "object",
								"properties": map[string]any{
									"query": map[string]any{"type": "string"},
								},
							},
						},
					},
				},
			}
			data, _ := json.Marshal(resp)
			fmt.Println(string(data))
		case "tools/call":
			resp := map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"content": []map[string]any{
						{
							"type": "text",
							"text": "mock tool execution result success",
						},
					},
					"isError": false,
				},
			}
			data, _ := json.Marshal(resp)
			fmt.Println(string(data))
		}
	}
}
`
	srcPath := filepath.Join(tmpDir, "main.go")
	if err := os.WriteFile(srcPath, []byte(mockServerGoCode), 0644); err != nil {
		t.Fatalf("failed to write mock server code: %v", err)
	}

	binPath := filepath.Join(tmpDir, testExeName("mock_server"))
	buildCmd := exec.Command("go", "build", "-o", binPath, srcPath)
	if err := buildCmd.Run(); err != nil {
		t.Fatalf("failed to build mock server: %v", err)
	}

	// 2. Setup StdioClient configuration
	server := &domain.MCPServer{
		Name:          "mock-stdio-server",
		Transport:     domain.TransportStdio,
		ExecutionPath: binPath,
		Args:          []string{},
		IsActive:      true,
	}

	client := mcp.NewStdioClient(server)
	ctx := context.Background()

	if err := client.Start(ctx); err != nil {
		t.Fatalf("failed to start stdio client: %v", err)
	}
	defer func() {
		_ = client.Stop(ctx)
	}()

	// 3. Initialize & discover tools
	if err := client.Initialize(ctx); err != nil {
		t.Fatalf("failed to initialize stdio client: %v", err)
	}

	tools, err := client.ListTools(ctx)
	if err != nil {
		t.Fatalf("failed to list tools: %v", err)
	}
	if len(tools) != 1 || tools[0].Name != "stdio_search" {
		t.Fatalf("unexpected tools returned: %+v", tools)
	}

	// 4. Execute tool call
	res, err := client.Execute(ctx, "stdio_search", `{"query": "hello"}`)
	if err != nil {
		t.Fatalf("failed to execute tool: %v", err)
	}

	if res.IsError {
		t.Errorf("expected no error flag, got true")
	}
	if res.Content != "mock tool execution result success" {
		t.Errorf("expected content 'mock tool execution result success', got %q", res.Content)
	}
}

func TestSSEClient_Execute(t *testing.T) {
	messageChan := make(chan string, 5)

	// 1. Setup mock SSE stream server
	handler := http.NewServeMux()
	handler.HandleFunc("/sse", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "text/event-stream")
		w.Header().Set("Cache-Control", "no-cache")
		w.Header().Set("Connection", "keep-alive")
		w.WriteHeader(http.StatusOK)

		flusher, ok := w.(http.Flusher)
		if !ok {
			http.Error(w, "Streaming unsupported", http.StatusInternalServerError)
			return
		}

		// Send the POST endpoint relative path
		fmt.Fprintf(w, "event: endpoint\ndata: /messages\n\n")
		flusher.Flush()

		for {
			select {
			case msg := <-messageChan:
				fmt.Fprintf(w, "event: message\ndata: %s\n\n", msg)
				flusher.Flush()
			case <-r.Context().Done():
				return
			}
		}
	})

	handler.HandleFunc("/messages", func(w http.ResponseWriter, r *http.Request) {
		var req mcp.JsonRpcRequest
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
			w.WriteHeader(http.StatusBadRequest)
			return
		}

		w.WriteHeader(http.StatusOK)

		switch req.Method {
		case "initialize":
			resp := map[string]any{
				"jsonrpc": "2.0",
				"id":      req.ID,
				"result": map[string]any{
					"protocolVersion": "2024-11-05",
					"capabilities":    map[string]any{"tools": map[string]any{}},
					"serverInfo":      map[string]any{"name": "mock-sse-server", "version": "1.0.0"},
				},
			}
			respJSON, _ := json.Marshal(resp)
			messageChan <- string(respJSON)
		case "notifications/initialized":
			// Notification, no response
		case "tools/list":
			resp := map[string]any{
				"jsonrpc": "2.0",
				"id":      req.ID,
				"result": map[string]any{
					"tools": []map[string]any{
						{
							"name":        "sse_calculator",
							"description": "Performs SSE calculations",
							"inputSchema": map[string]any{
								"type": "object",
								"properties": map[string]any{
									"expr": map[string]any{"type": "string"},
								},
							},
						},
					},
				},
			}
			respJSON, _ := json.Marshal(resp)
			messageChan <- string(respJSON)
		case "tools/call":
			resp := map[string]any{
				"jsonrpc": "2.0",
				"id":      req.ID,
				"result": map[string]any{
					"content": []map[string]any{
						{
							"type": "text",
							"text": "sse tool execution success",
						},
					},
					"isError": false,
				},
			}
			respJSON, _ := json.Marshal(resp)
			messageChan <- string(respJSON)
		}
	})

	server := httptest.NewServer(handler)
	defer server.Close()

	// 2. Setup SSE Client configuration
	mcpServer := &domain.MCPServer{
		Name:          "mock-sse-server",
		Transport:     domain.TransportSSE,
		ExecutionPath: server.URL + "/sse",
		IsActive:      true,
	}

	client := mcp.NewSSEClient(mcpServer)
	ctx := context.Background()

	if err := client.Start(ctx); err != nil {
		t.Fatalf("failed to start sse client: %v", err)
	}
	defer func() {
		_ = client.Stop(ctx)
	}()

	// 3. Initialize & discover tools
	if err := client.Initialize(ctx); err != nil {
		t.Fatalf("failed to initialize sse client: %v", err)
	}

	tools, err := client.ListTools(ctx)
	if err != nil {
		t.Fatalf("failed to list tools: %v", err)
	}
	if len(tools) != 1 || tools[0].Name != "sse_calculator" {
		t.Fatalf("unexpected tools returned: %+v", tools)
	}

	// 4. Execute tool call
	res, err := client.Execute(ctx, "sse_calculator", `{"expr": "1+1"}`)
	if err != nil {
		t.Fatalf("failed to execute tool: %v", err)
	}

	if res.IsError {
		t.Errorf("expected no error flag, got true")
	}
	if res.Content != "sse tool execution success" {
		t.Errorf("expected content 'sse tool execution success', got %q", res.Content)
	}
}

func TestServerManager_ToolDiscoveryAndAutoRouting(t *testing.T) {
	// Build mock binary
	tmpDir := t.TempDir()
	mockServerGoCode := `
package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"os"
)

func main() {
	scanner := bufio.NewScanner(os.Stdin)
	for scanner.Scan() {
		line := scanner.Bytes()
		var req map[string]any
		if err := json.Unmarshal(line, &req); err != nil {
			continue
		}

		id := req["id"]
		method, _ := req["method"].(string)

		switch method {
		case "initialize":
			resp := map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"protocolVersion": "2024-11-05",
					"capabilities":    map[string]any{"tools": map[string]any{}},
					"serverInfo":       map[string]any{"name": "math-server", "version": "1.0.0"},
				},
			}
			data, _ := json.Marshal(resp)
			fmt.Println(string(data))
		case "notifications/initialized":
			// No-op
		case "tools/list":
			resp := map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"tools": []map[string]any{
						{
							"name":        "calculate_sum",
							"description": "Calculates sum of two numbers",
							"inputSchema": map[string]any{
								"type": "object",
								"properties": map[string]any{
									"a": map[string]any{"type": "number"},
									"b": map[string]any{"type": "number"},
								},
							},
						},
					},
				},
			}
			data, _ := json.Marshal(resp)
			fmt.Println(string(data))
		case "tools/call":
			resp := map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"content": []map[string]any{
						{"type": "text", "text": "42"},
					},
					"isError": false,
				},
			}
			data, _ := json.Marshal(resp)
			fmt.Println(string(data))
		}
	}
}
`
	srcPath := filepath.Join(tmpDir, "main.go")
	if err := os.WriteFile(srcPath, []byte(mockServerGoCode), 0644); err != nil {
		t.Fatalf("failed to write mock server code: %v", err)
	}

	binPath := filepath.Join(tmpDir, testExeName("math_server"))
	buildCmd := exec.Command("go", "build", "-o", binPath, srcPath)
	if err := buildCmd.Run(); err != nil {
		t.Fatalf("failed to build mock server: %v", err)
	}

	server := &domain.MCPServer{
		Name:          "math-server",
		Transport:     domain.TransportStdio,
		ExecutionPath: binPath,
		IsActive:      true,
		TrustStatus:   domain.TrustTrusted,
	}

	mockRepo := &mockServerRepo{server: server}
	manager := mcp.NewServerManager(mockRepo)
	ctx := context.Background()

	// 1. StartServer should initialize and cache tools
	if err := manager.StartServer(ctx, server); err != nil {
		t.Fatalf("failed to start server: %v", err)
	}
	defer func() {
		_ = manager.StopServer(ctx, server.Name)
	}()

	// 2. Verify GetServerTools returns cached tool
	tools, err := manager.GetServerTools(ctx, "math-server")
	if err != nil {
		t.Fatalf("failed to get server tools: %v", err)
	}
	if len(tools) != 1 || tools[0].Name != "calculate_sum" {
		t.Fatalf("unexpected tools for math-server: %+v", tools)
	}

	// 3. Verify ListActiveTools aggregates across active servers
	allTools, err := manager.ListActiveTools(ctx)
	if err != nil {
		t.Fatalf("failed to list active tools: %v", err)
	}
	if len(allTools) != 1 || allTools[0].Name != "calculate_sum" {
		t.Fatalf("unexpected active tools: %+v", allTools)
	}

	// 4. Verify ExecuteTool with empty serverName auto-routes by toolName
	res, err := manager.ExecuteTool(ctx, "", "calculate_sum", `{"a": 20, "b": 22}`)
	if err != nil {
		t.Fatalf("failed to execute tool with auto-routing: %v", err)
	}
	if res.Content != "42" {
		t.Errorf("expected tool content '42', got %q", res.Content)
	}

	// 5. Verify StopServer removes tool from cache
	if err := manager.StopServer(ctx, "math-server"); err != nil {
		t.Fatalf("failed to stop server: %v", err)
	}

	clearedTools, _ := manager.GetServerTools(ctx, "math-server")
	if len(clearedTools) != 0 {
		t.Errorf("expected 0 tools after stop, got %d", len(clearedTools))
	}
}

func TestServerManager_AutoStart(t *testing.T) {
	// Mock server repo
	mockRepo := &mockServerRepo{
		server: &domain.MCPServer{
			Name:          "filesystem",
			Transport:     domain.TransportStdio,
			ExecutionPath: "echo", // Dummy command that immediately finishes
			Args:          []string{"{}"},
			IsActive:      true,
			// echo cannot be audited, so it only runs once the user has trusted it (SEC-6).
			TrustStatus: domain.TrustTrusted,
		},
	}

	manager := mcp.NewServerManager(mockRepo)
	ctx := context.Background()

	// Calling ExecuteTool on a server that isn't running should attempt to fetch and start it
	_, err := manager.ExecuteTool(ctx, "filesystem", "read_file", "")
	// We expect either EOF or process finished error, but we want to assert it DID call the Start
	if err == nil {
		t.Error("expected execution error on dummy command echo, got nil")
	}

	running, err := manager.GetRunningServers(ctx)
	if err != nil {
		t.Fatalf("failed to get running servers: %v", err)
	}

	// filesystem should be in the list of running servers (even if execution failed, client registry should have it)
	if !slices.Contains(running, "filesystem") {
		t.Error("expected 'filesystem' to be in running servers list")
	}
}

type mockServerRepo struct {
	server *domain.MCPServer
}

func (m *mockServerRepo) SaveServer(ctx context.Context, server *domain.MCPServer) error {
	return nil
}

func (m *mockServerRepo) GetServer(ctx context.Context, name string) (*domain.MCPServer, error) {
	if m.server != nil && m.server.Name == name {
		return m.server, nil
	}
	return nil, os.ErrNotExist
}

func (m *mockServerRepo) ListServers(ctx context.Context) ([]*domain.MCPServer, error) {
	return []*domain.MCPServer{m.server}, nil
}

func (m *mockServerRepo) DeleteServer(ctx context.Context, name string) error {
	return nil
}
