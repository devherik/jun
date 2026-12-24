// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

//go:build !windows

package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"testing"
	"time"

	"github.com/devherik/jun/harness/infrastructure/persistence/sqlite"
	"github.com/devherik/jun/harness/infrastructure/rpc/pb"
	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/credentials/insecure"
	"google.golang.org/grpc/metadata"
	"google.golang.org/grpc/status"
)

// TestReleaseBundle_EndToEndChecklist exercises the full Phase 5.2 MVP release verification
// checklist against a real jun-daemon subprocess running with an isolated HOME directory:
//
//  1. Clean fresh launch (creates ~/.jun/jun.db at SchemaVersion, ~/.jun/config.json, ~/.jun_daemon_token).
//  2. Gemini API key encryption/masking + Gemini & Ollama local LLM streaming inference.
//  3. STDIO (auto-audited source entrypoint) & SSE (explicitly trusted) MCP server registration and execution.
//  4. Human-in-the-Loop (HITL) approval gate: Reject, Approve Once, and Approve & Mark Safe.
//  5. RAG document indexing, FTS5 search, and agentic rag_search retrieval in workflow loop.
//  6. Graceful SIGTERM shutdown: clean exit, token removal, and zero orphaned MCP child processes.
func TestReleaseBundle_EndToEndChecklist(t *testing.T) {
	tmpRoot := t.TempDir()
	homeDir := filepath.Join(tmpRoot, "home")
	junDir := filepath.Join(homeDir, ".jun")
	if err := os.MkdirAll(junDir, 0700); err != nil {
		t.Fatalf("create ~/.jun dir: %v", err)
	}

	daemonBin := os.Getenv("JUN_E2E_DAEMON_BIN")
	if daemonBin == "" {
		daemonBin = filepath.Join(tmpRoot, "jun-daemon")
		build := exec.Command("go", "build", "-o", daemonBin, ".")
		if out, err := build.CombinedOutput(); err != nil {
			t.Fatalf("build jun-daemon: %v\n%s", err, string(out))
		}
	}

	port := freeLoopbackPort(t)
	dbPath := filepath.Join(junDir, "jun.db")
	cfgPath := filepath.Join(junDir, "config.json")
	tokenPath := filepath.Join(homeDir, ".jun_daemon_token")

	cmd := exec.Command(daemonBin,
		"-port", strconv.Itoa(port),
		"-db", dbPath,
		"-config", cfgPath,
		"-token-file", tokenPath,
	)
	cmd.Env = append(os.Environ(),
		"HOME="+homeDir,
		"USERPROFILE="+homeDir,
		"DEVELOPMENT=false",
	)
	var daemonLogs strings.Builder
	cmd.Stdout = &daemonLogs
	cmd.Stderr = &daemonLogs

	if err := cmd.Start(); err != nil {
		t.Fatalf("start jun-daemon: %v", err)
	}
	daemonExited := make(chan error, 1)
	go func() { daemonExited <- cmd.Wait() }()
	t.Cleanup(func() {
		if cmd.Process != nil {
			_ = cmd.Process.Kill()
		}
	})

	// -------------------------------------------------------------------------
	// 1. Clean Fresh Launch Verification
	// -------------------------------------------------------------------------
	token := waitForTokenFile(t, tokenPath, daemonExited, &daemonLogs)

	for _, secretFile := range []string{tokenPath, filepath.Join(homeDir, ".jun_master_key"), cfgPath} {
		info, err := os.Stat(secretFile)
		if err != nil {
			t.Fatalf("expected %s to exist on fresh launch: %v", secretFile, err)
		}
		if perm := info.Mode().Perm(); perm != 0600 {
			t.Errorf("expected %s permissions 0600, got %04o", secretFile, perm)
		}
	}

	conn, err := grpc.NewClient(
		fmt.Sprintf("127.0.0.1:%d", port),
		grpc.WithTransportCredentials(insecure.NewCredentials()),
	)
	if err != nil {
		t.Fatalf("dial daemon gRPC: %v", err)
	}
	defer conn.Close()
	client := pb.NewDaemonServiceClient(conn)

	// Unauthenticated call must fail with codes.Unauthenticated.
	if _, err := client.ListSessions(context.Background(), &pb.Empty{}); status.Code(err) != codes.Unauthenticated {
		t.Fatalf("unauthenticated ListSessions: got %v, want Unauthenticated", err)
	}

	authCtx := func() (context.Context, context.CancelFunc) {
		ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
		return metadata.AppendToOutgoingContext(ctx, "authorization", "Bearer "+token), cancel
	}

	// Verify SQLite schema version and default template safety (SEC-6: no active npx server).
	ctx, cancel := authCtx()
	mcpList, err := client.ListMCPServers(ctx, &pb.Empty{})
	cancel()
	if err != nil {
		t.Fatalf("ListMCPServers on fresh launch: %v", err)
	}
	for _, s := range mcpList.GetServers() {
		if s.GetIsActive() {
			t.Fatalf("fresh launch must not auto-activate template MCP server %q", s.GetName())
		}
	}

	rawDB, err := sql.Open("sqlite", dbPath)
	if err != nil {
		t.Fatalf("open sqlite db: %v", err)
	}
	defer rawDB.Close()

	var userVersion int
	if err := rawDB.QueryRow("PRAGMA user_version;").Scan(&userVersion); err != nil {
		t.Fatalf("read user_version: %v", err)
	}
	if userVersion != sqlite.SchemaVersion {
		t.Fatalf("expected PRAGMA user_version = %d, got %d", sqlite.SchemaVersion, userVersion)
	}

	// Set sandbox path to tmpRoot so native file/terminal tools operate inside the test workspace.
	ctx, cancel = authCtx()
	_, err = client.UpdateSecuritySettings(ctx, &pb.UpdateSecuritySettingsRequest{
		Settings: &pb.SecuritySettings{
			SandboxMode:         "SANDBOXED",
			SandboxPath:         tmpRoot,
			AllowFileTools:      true,
			AllowTerminalTool:   true,
			RequireTerminalHitl: true,
		},
	})
	cancel()
	if err != nil {
		t.Fatalf("UpdateSecuritySettings: %v", err)
	}

	// -------------------------------------------------------------------------
	// 2. Gemini API Key Configuration & Ollama Local LLM Inference
	// -------------------------------------------------------------------------
	var (
		geminiMu       sync.Mutex
		geminiRequests []map[string]any
		geminiMode     = "simple_text"
	)
	geminiSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if gotKey := r.Header.Get("x-goog-api-key"); gotKey != "AIzaSyTestSecretKey9876" {
			http.Error(w, "invalid api key header", http.StatusUnauthorized)
			return
		}
		if strings.Contains(r.URL.RawQuery, "AIzaSy") {
			http.Error(w, "api key leaked in query string", http.StatusBadRequest)
			return
		}
		body, _ := io.ReadAll(r.Body)
		var payload map[string]any
		_ = json.Unmarshal(body, &payload)

		geminiMu.Lock()
		geminiRequests = append(geminiRequests, payload)
		mode := geminiMode
		turnCount := len(geminiRequests)
		geminiMu.Unlock()

		w.Header().Set("Content-Type", "text/event-stream")
		switch mode {
		case "simple_text":
			writeGeminiSSEText(w, "Hello from Gemini E2E!")
		case "rag_flow":
			if turnCount == 1 {
				writeGeminiSSEToolCall(w, "rag_search", map[string]any{"query": "sqlite port"})
			} else {
				writeGeminiSSEText(w, "RAG confirmed: WAL mode on port 50051.")
			}
		case "mcp_stdio_flow":
			if turnCount == 1 {
				writeGeminiSSEToolCall(w, "stdio_echo", map[string]any{"msg": "ping-stdio"})
			} else {
				writeGeminiSSEText(w, "STDIO answered: pong:ping-stdio")
			}
		case "mcp_sse_flow":
			if turnCount == 1 {
				writeGeminiSSEToolCall(w, "sse_calc", map[string]any{"expr": "6*7"})
			} else {
				writeGeminiSSEText(w, "SSE answered: 42")
			}
		case "hitl_deny_flow":
			if turnCount == 1 {
				writeGeminiSSEToolCall(w, "run_terminal_command", map[string]any{"command": "echo should-not-run"})
			} else {
				writeGeminiSSEText(w, "Command was denied by user.")
			}
		case "hitl_mark_safe_flow":
			if turnCount == 1 {
				writeGeminiSSEToolCall(w, "run_terminal_command", map[string]any{"command": "echo safe-command-ok"})
			} else {
				writeGeminiSSEText(w, "Safe command executed.")
			}
		}
	}))
	defer geminiSrv.Close()

	// Find seeded GEMINI and OLLAMA provider IDs.
	ctx, cancel = authCtx()
	provResp, err := client.ListLLMProviders(ctx, &pb.Empty{})
	cancel()
	if err != nil {
		t.Fatalf("ListLLMProviders: %v", err)
	}
	var geminiID, ollamaID string
	for _, p := range provResp.GetProviders() {
		switch p.GetProvider() {
		case "GEMINI":
			geminiID = p.GetId()
		case "OLLAMA":
			ollamaID = p.GetId()
		}
	}
	if geminiID == "" || ollamaID == "" {
		t.Fatalf("expected seeded GEMINI and OLLAMA providers, got gemini=%q ollama=%q", geminiID, ollamaID)
	}

	ctx, cancel = authCtx()
	_, err = client.SaveLLMProvider(ctx, &pb.SaveLLMProviderRequest{
		Provider: &pb.LLMProviderConfig{
			Id:       geminiID,
			Provider: "GEMINI",
			ApiKey:   "AIzaSyTestSecretKey9876",
			BaseUrl:  geminiSrv.URL,
			IsActive: true,
		},
	})
	cancel()
	if err != nil {
		t.Fatalf("SaveLLMProvider(GEMINI): %v", err)
	}

	// Verify API key is masked in gRPC response, encrypted in SQLite, and redacted in config.json.
	ctx, cancel = authCtx()
	provResp, err = client.ListLLMProviders(ctx, &pb.Empty{})
	cancel()
	if err != nil {
		t.Fatalf("ListLLMProviders after save: %v", err)
	}
	for _, p := range provResp.GetProviders() {
		if p.GetProvider() == "GEMINI" {
			if p.GetApiKey() != "••••••••9876" {
				t.Fatalf("expected masked Gemini key ••••••••9876, got %q", p.GetApiKey())
			}
		}
	}
	var storedCiphertext string
	if err := rawDB.QueryRow("SELECT api_key FROM llm_providers WHERE id = ?;", geminiID).Scan(&storedCiphertext); err != nil {
		t.Fatalf("query stored api_key: %v", err)
	}
	if strings.Contains(storedCiphertext, "AIzaSyTestSecretKey9876") || storedCiphertext == "" {
		t.Fatalf("expected encrypted api_key in SQLite, got %q", storedCiphertext)
	}
	cfgBytes, err := os.ReadFile(cfgPath)
	if err != nil {
		t.Fatalf("read config.json: %v", err)
	}
	if strings.Contains(string(cfgBytes), "AIzaSyTestSecretKey9876") {
		t.Fatalf("plaintext API key leaked into config.json")
	}

	// Create session and run Gemini workflow.
	ctx, cancel = authCtx()
	sessResp, err := client.CreateSession(ctx, &pb.CreateSessionRequest{Title: "E2E Verification"})
	cancel()
	if err != nil {
		t.Fatalf("CreateSession: %v", err)
	}
	sessionID := sessResp.GetSession().GetId()

	finalAns, events := runWorkflowAndCollect(t, client, token, sessionID, "Say hello", "", nil)
	if finalAns != "Hello from Gemini E2E!" {
		t.Fatalf("Gemini workflow final_response = %q, want %q (events=%v)", finalAns, "Hello from Gemini E2E!", events)
	}

	// Configure Ollama local LLM and verify inference with dynamic model selection.
	ollamaSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/api/chat" {
			http.NotFound(w, r)
			return
		}
		w.Header().Set("Content-Type", "application/x-ndjson")
		_, _ = fmt.Fprintln(w, `{"model":"llama3.1:8b","message":{"role":"assistant","content":"Local Ollama "},"done":false}`)
		_, _ = fmt.Fprintln(w, `{"model":"llama3.1:8b","message":{"role":"assistant","content":"inference OK!"},"done":true,"prompt_eval_count":11,"eval_count":5}`)
	}))
	defer ollamaSrv.Close()

	ctx, cancel = authCtx()
	_, err = client.SaveLLMProvider(ctx, &pb.SaveLLMProviderRequest{
		Provider: &pb.LLMProviderConfig{
			Id:       ollamaID,
			Provider: "OLLAMA",
			BaseUrl:  ollamaSrv.URL,
			IsActive: true,
		},
	})
	cancel()
	if err != nil {
		t.Fatalf("SaveLLMProvider(OLLAMA): %v", err)
	}

	ctx, cancel = authCtx()
	_, err = client.SaveLLMModel(ctx, &pb.SaveLLMModelRequest{
		Model: &pb.LLMModel{
			ProviderId:  ollamaID,
			ModelName:   "llama3.1:8b",
			DisplayName: "Llama 3.1 8B",
			IsActive:    true,
		},
	})
	cancel()
	if err != nil {
		t.Fatalf("SaveLLMModel(llama3.1:8b): %v", err)
	}

	ollamaAns, _ := runWorkflowAndCollect(t, client, token, sessionID, "Test local model", "llama3.1:8b", nil)
	if ollamaAns != "Local Ollama inference OK!" {
		t.Fatalf("Ollama workflow final_response = %q, want %q", ollamaAns, "Local Ollama inference OK!")
	}

	// Switch back to Gemini for multi-turn tool & MCP tests.
	ctx, cancel = authCtx()
	_, err = client.SaveLLMProvider(ctx, &pb.SaveLLMProviderRequest{
		Provider: &pb.LLMProviderConfig{
			Id:       geminiID,
			Provider: "GEMINI",
			ApiKey:   "••••••••9876", // Masked key must preserve stored key (SEC-4).
			BaseUrl:  geminiSrv.URL,
			IsActive: true,
		},
	})
	cancel()
	if err != nil {
		t.Fatalf("re-activate GEMINI with masked key: %v", err)
	}

	// -------------------------------------------------------------------------
	// 3. STDIO & SSE MCP Server Registration, Static Audit & Execution
	// -------------------------------------------------------------------------
	stdioBin, stdioSrc, stdioPidFile := buildMockStdioMCPServer(t, tmpRoot)

	// Passing stdioSrc (.go file with no network/shell imports) as an argument allows the static
	// code audit to read the entrypoint and auto-promote the STDIO server to TRUSTED.
	ctx, cancel = authCtx()
	_, err = client.SaveMCPServer(ctx, &pb.SaveMCPServerRequest{
		Server: &pb.MCPServer{
			Name:          "stdio-echo-srv",
			Transport:     "STDIO",
			ExecutionPath: stdioBin,
			Args:          []string{stdioSrc, stdioPidFile},
			IsActive:      true,
		},
	})
	cancel()
	if err != nil {
		t.Fatalf("SaveMCPServer(STDIO): %v", err)
	}

	// Set up SSE MCP server. Because an HTTP URL has no local source file to audit, SEC-6 requires
	// explicit user trust before it starts.
	sseServer := newMockSSEMCPServer(t)

	ctx, cancel = authCtx()
	_, err = client.SaveMCPServer(ctx, &pb.SaveMCPServerRequest{
		Server: &pb.MCPServer{
			Name:          "sse-calc-srv",
			Transport:     "SSE",
			ExecutionPath: sseServer.URL + "/sse",
			IsActive:      true,
		},
	})
	cancel()
	if err == nil {
		t.Fatalf("expected untrusted SSE server with IsActive=true to require explicit TrustMCPServer")
	}

	ctx, cancel = authCtx()
	_, err = client.TrustMCPServer(ctx, &pb.TrustMCPServerRequest{
		Name:        "sse-calc-srv",
		TrustStatus: "TRUSTED",
	})
	cancel()
	if err != nil {
		t.Fatalf("TrustMCPServer(SSE): %v", err)
	}

	// Verify both STDIO and SSE servers are running and exposing their tools.
	ctx, cancel = authCtx()
	mcpList, err = client.ListMCPServers(ctx, &pb.Empty{})
	cancel()
	if err != nil {
		t.Fatalf("ListMCPServers after registration: %v", err)
	}
	runningServers := map[string]bool{}
	for _, s := range mcpList.GetServers() {
		if s.GetIsRunning() && len(s.GetTools()) > 0 {
			runningServers[s.GetName()] = true
		}
	}
	if !runningServers["stdio-echo-srv"] || !runningServers["sse-calc-srv"] {
		t.Fatalf("expected both stdio-echo-srv and sse-calc-srv running with tools, got %+v", mcpList.GetServers())
	}

	// Execute STDIO MCP tool call with HITL approval.
	geminiMu.Lock()
	geminiRequests = nil
	geminiMode = "mcp_stdio_flow"
	geminiMu.Unlock()

	stdioAns, _ := runWorkflowAndCollect(t, client, token, sessionID, "Call stdio tool", "", func(ev *pb.ToolApprovalRequiredEvent) {
		c, cancel := authCtx()
		defer cancel()
		_, err := client.ApproveToolCall(c, &pb.ApproveToolCallRequest{
			ApprovalId: ev.GetApprovalId(),
			Approved:   true,
		})
		if err != nil {
			t.Errorf("ApproveToolCall(stdio): %v", err)
		}
	})
	if stdioAns != "STDIO answered: pong:ping-stdio" {
		t.Fatalf("STDIO MCP workflow answer = %q", stdioAns)
	}

	// Execute SSE MCP tool call with HITL approval.
	geminiMu.Lock()
	geminiRequests = nil
	geminiMode = "mcp_sse_flow"
	geminiMu.Unlock()

	sseAns, _ := runWorkflowAndCollect(t, client, token, sessionID, "Call sse tool", "", func(ev *pb.ToolApprovalRequiredEvent) {
		c, cancel := authCtx()
		defer cancel()
		_, err := client.ApproveToolCall(c, &pb.ApproveToolCallRequest{
			ApprovalId: ev.GetApprovalId(),
			Approved:   true,
		})
		if err != nil {
			t.Errorf("ApproveToolCall(sse): %v", err)
		}
	})
	if sseAns != "SSE answered: 42" {
		t.Fatalf("SSE MCP workflow answer = %q", sseAns)
	}

	// -------------------------------------------------------------------------
	// 4. Human-in-the-Loop (HITL) Approval Flows: Deny & Approve + Mark Safe
	// -------------------------------------------------------------------------
	geminiMu.Lock()
	geminiRequests = nil
	geminiMode = "hitl_deny_flow"
	geminiMu.Unlock()

	var deniedApprovalID string
	denyAns, _ := runWorkflowAndCollect(t, client, token, sessionID, "Run denied command", "", func(ev *pb.ToolApprovalRequiredEvent) {
		deniedApprovalID = ev.GetApprovalId()
		c, cancel := authCtx()
		defer cancel()
		_, err := client.ApproveToolCall(c, &pb.ApproveToolCallRequest{
			ApprovalId: ev.GetApprovalId(),
			Approved:   false,
		})
		if err != nil {
			t.Errorf("ApproveToolCall(deny): %v", err)
		}
	})
	if denyAns != "Command was denied by user." {
		t.Fatalf("HITL deny flow answer = %q", denyAns)
	}
	var approvalStatus string
	if err := rawDB.QueryRow("SELECT status FROM tool_approvals WHERE id = ?;", deniedApprovalID).Scan(&approvalStatus); err != nil {
		t.Fatalf("query denied approval status: %v", err)
	}
	if approvalStatus != "REJECTED" {
		t.Fatalf("expected tool_approvals.status = REJECTED, got %q", approvalStatus)
	}

	// Approve & Mark Safe: first run prompts for approval with mark_safe=true; second run must
	// execute without prompting for approval.
	geminiMu.Lock()
	geminiRequests = nil
	geminiMode = "hitl_mark_safe_flow"
	geminiMu.Unlock()

	firstRunPrompts := 0
	safeAns1, _ := runWorkflowAndCollect(t, client, token, sessionID, "Run safe command first time", "", func(ev *pb.ToolApprovalRequiredEvent) {
		firstRunPrompts++
		c, cancel := authCtx()
		defer cancel()
		_, err := client.ApproveToolCall(c, &pb.ApproveToolCallRequest{
			ApprovalId: ev.GetApprovalId(),
			Approved:   true,
			MarkSafe:   true,
		})
		if err != nil {
			t.Errorf("ApproveToolCall(mark_safe): %v", err)
		}
	})
	if firstRunPrompts != 1 || safeAns1 != "Safe command executed." {
		t.Fatalf("expected 1 approval prompt on first run, got %d (ans=%q)", firstRunPrompts, safeAns1)
	}

	geminiMu.Lock()
	geminiRequests = nil
	geminiMode = "hitl_mark_safe_flow"
	geminiMu.Unlock()

	secondRunPrompts := 0
	safeAns2, _ := runWorkflowAndCollect(t, client, token, sessionID, "Run safe command second time", "", func(ev *pb.ToolApprovalRequiredEvent) {
		secondRunPrompts++
		c, cancel := authCtx()
		defer cancel()
		_, _ = client.ApproveToolCall(c, &pb.ApproveToolCallRequest{
			ApprovalId: ev.GetApprovalId(),
			Approved:   false,
		})
	})
	if secondRunPrompts != 0 || safeAns2 != "Safe command executed." {
		t.Fatalf("expected 0 approval prompts after MarkSafe, got %d (ans=%q)", secondRunPrompts, safeAns2)
	}

	// -------------------------------------------------------------------------
	// 5. RAG Document Indexing & Retrieval in Agent Reasoning Loop
	// -------------------------------------------------------------------------
	ctx, cancel = authCtx()
	_, err = client.IndexDocument(ctx, &pb.IndexDocumentRequest{
		DocumentName: "architecture_spec.md",
		Content:      "Project Jun uses modernc.org/sqlite in WAL mode on loopback port 50051.",
	})
	cancel()
	if err != nil {
		t.Fatalf("IndexDocument: %v", err)
	}

	ctx, cancel = authCtx()
	searchResp, err := client.SearchDocuments(ctx, &pb.SearchDocumentsRequest{
		Query:      "sqlite port",
		MaxResults: 3,
	})
	cancel()
	if err != nil || len(searchResp.GetResults()) == 0 {
		t.Fatalf("SearchDocuments: err=%v results=%v", err, searchResp.GetResults())
	}

	geminiMu.Lock()
	geminiRequests = nil
	geminiMode = "rag_flow"
	geminiMu.Unlock()

	ragAns, _ := runWorkflowAndCollect(t, client, token, sessionID, "What port and sqlite mode does Jun use?", "", nil)
	if ragAns != "RAG confirmed: WAL mode on port 50051." {
		t.Fatalf("RAG workflow answer = %q", ragAns)
	}

	// Verify telemetry was recorded for LLM and Tool calls.
	ctx, cancel = authCtx()
	llmCalls, err := client.GetLLMCalls(ctx, &pb.GetLLMCallsRequest{SessionId: sessionID})
	cancel()
	if err != nil || len(llmCalls.GetCalls()) == 0 {
		t.Fatalf("GetLLMCalls: err=%v count=%d", err, len(llmCalls.GetCalls()))
	}
	ctx, cancel = authCtx()
	toolCalls, err := client.GetToolCalls(ctx, &pb.GetToolCallsRequest{SessionId: sessionID})
	cancel()
	if err != nil || len(toolCalls.GetCalls()) < 5 {
		t.Fatalf("GetToolCalls: err=%v count=%d", err, len(toolCalls.GetCalls()))
	}

	// -------------------------------------------------------------------------
	// 6. Graceful Application Shutdown (Zero Orphaned Subprocesses)
	// -------------------------------------------------------------------------
	pidBytes, err := os.ReadFile(stdioPidFile)
	if err != nil {
		t.Fatalf("read stdio MCP child PID: %v", err)
	}
	childPID, err := strconv.Atoi(strings.TrimSpace(string(pidBytes)))
	if err != nil || childPID <= 0 {
		t.Fatalf("invalid child PID %q: %v", string(pidBytes), err)
	}

	if err := cmd.Process.Signal(syscall.SIGTERM); err != nil {
		t.Fatalf("send SIGTERM to daemon: %v", err)
	}

	select {
	case waitErr := <-daemonExited:
		if waitErr != nil {
			t.Fatalf("daemon exited with non-zero status on SIGTERM: %v\nLogs:\n%s", waitErr, daemonLogs.String())
		}
	case <-time.After(10 * time.Second):
		t.Fatalf("daemon did not shut down within 10s of SIGTERM\nLogs:\n%s", daemonLogs.String())
	}

	// Token file must be removed on graceful shutdown.
	if _, err := os.Stat(tokenPath); !os.IsNotExist(err) {
		t.Errorf("expected %s to be removed on shutdown, stat err = %v", tokenPath, err)
	}

	// Child STDIO MCP process must be terminated (no zombie/orphan left behind).
	waitForProcessGone(t, childPID, 3*time.Second)
}

func freeLoopbackPort(t *testing.T) int {
	t.Helper()
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("allocate free port: %v", err)
	}
	defer l.Close()
	return l.Addr().(*net.TCPAddr).Port
}

func waitForTokenFile(t *testing.T, tokenPath string, exited <-chan error, logs *strings.Builder) string {
	t.Helper()
	deadline := time.Now().Add(10 * time.Second)
	for time.Now().Before(deadline) {
		select {
		case err := <-exited:
			t.Fatalf("daemon exited prematurely before writing token: %v\nLogs:\n%s", err, logs.String())
		default:
		}
		if data, err := os.ReadFile(tokenPath); err == nil {
			tok := strings.TrimSpace(string(data))
			if len(tok) >= 32 {
				return tok
			}
		}
		time.Sleep(25 * time.Millisecond)
	}
	t.Fatalf("timed out waiting for auth token at %s\nLogs:\n%s", tokenPath, logs.String())
	return ""
}

func runWorkflowAndCollect(
	t *testing.T,
	client pb.DaemonServiceClient,
	token string,
	sessionID string,
	prompt string,
	modelOverride string,
	onApproval func(*pb.ToolApprovalRequiredEvent),
) (string, []string) {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()
	ctx = metadata.AppendToOutgoingContext(ctx, "authorization", "Bearer "+token)

	stream, err := client.ExecuteWorkflow(ctx, &pb.WorkflowRequest{
		SessionId:     sessionID,
		ModelOverride: modelOverride,
		UserPrompt:    prompt,
		Agent: &pb.Agent{
			Id:                 "agent-e2e",
			Name:               "Jun E2E Agent",
			SystemInstructions: "You are a concise verification agent.",
		},
	})
	if err != nil {
		t.Fatalf("ExecuteWorkflow(%q): %v", prompt, err)
	}

	var (
		finalResp string
		events    []string
	)
	for {
		msg, err := stream.Recv()
		if err == io.EOF {
			break
		}
		if err != nil {
			t.Fatalf("ExecuteWorkflow(%q) stream Recv: %v", prompt, err)
		}
		switch ev := msg.GetEvent().(type) {
		case *pb.WorkflowResponse_Token:
			events = append(events, "token:"+ev.Token)
		case *pb.WorkflowResponse_ToolStart:
			events = append(events, "tool_start:"+ev.ToolStart.GetToolName())
		case *pb.WorkflowResponse_ToolComplete:
			events = append(events, "tool_complete:"+ev.ToolComplete.GetToolName())
		case *pb.WorkflowResponse_ToolApprovalRequired:
			events = append(events, "approval:"+ev.ToolApprovalRequired.GetToolName())
			if onApproval != nil {
				go onApproval(ev.ToolApprovalRequired)
			}
		case *pb.WorkflowResponse_FinalResponse:
			finalResp = ev.FinalResponse
			events = append(events, "final:"+ev.FinalResponse)
		case *pb.WorkflowResponse_Error:
			t.Fatalf("ExecuteWorkflow(%q) returned workflow error event: %s", prompt, ev.Error)
		}
	}
	return finalResp, events
}

func writeGeminiSSEText(w http.ResponseWriter, text string) {
	chunk := map[string]any{
		"candidates": []map[string]any{
			{
				"content": map[string]any{
					"role":  "model",
					"parts": []map[string]any{{"text": text}},
				},
			},
		},
		"usageMetadata": map[string]any{
			"promptTokenCount":     10,
			"candidatesTokenCount": 5,
			"totalTokenCount":      15,
		},
	}
	data, _ := json.Marshal(chunk)
	_, _ = fmt.Fprintf(w, "data: %s\n\n", string(data))
	if f, ok := w.(http.Flusher); ok {
		f.Flush()
	}
}

func writeGeminiSSEToolCall(w http.ResponseWriter, name string, args map[string]any) {
	chunk := map[string]any{
		"candidates": []map[string]any{
			{
				"content": map[string]any{
					"role": "model",
					"parts": []map[string]any{
						{
							"functionCall": map[string]any{
								"name": name,
								"args": args,
							},
						},
					},
				},
			},
		},
		"usageMetadata": map[string]any{
			"promptTokenCount":     12,
			"candidatesTokenCount": 6,
			"totalTokenCount":      18,
		},
	}
	data, _ := json.Marshal(chunk)
	_, _ = fmt.Fprintf(w, "data: %s\n\n", string(data))
	if f, ok := w.(http.Flusher); ok {
		f.Flush()
	}
}

func buildMockStdioMCPServer(t *testing.T, dir string) (binPath, srcPath, pidFile string) {
	t.Helper()
	src := `package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"os"
	"strconv"
)

func main() {
	if len(os.Args) >= 3 {
		_ = os.WriteFile(os.Args[2], []byte(strconv.Itoa(os.Getpid())), 0600)
	}
	scanner := bufio.NewScanner(os.Stdin)
	for scanner.Scan() {
		var req map[string]any
		if err := json.Unmarshal(scanner.Bytes(), &req); err != nil {
			continue
		}
		id := req["id"]
		method, _ := req["method"].(string)
		switch method {
		case "initialize":
			out, _ := json.Marshal(map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"protocolVersion": "2024-11-05",
					"capabilities":    map[string]any{"tools": map[string]any{}},
					"serverInfo":      map[string]any{"name": "stdio-echo-srv", "version": "1.0.0"},
				},
			})
			fmt.Println(string(out))
		case "tools/list":
			out, _ := json.Marshal(map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"tools": []map[string]any{
						{
							"name":        "stdio_echo",
							"description": "Echoes msg",
							"inputSchema": map[string]any{
								"type": "object",
								"properties": map[string]any{
									"msg": map[string]any{"type": "string"},
								},
							},
						},
					},
				},
			})
			fmt.Println(string(out))
		case "tools/call":
			params, _ := req["params"].(map[string]any)
			args, _ := params["arguments"].(map[string]any)
			msg, _ := args["msg"].(string)
			out, _ := json.Marshal(map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"content": []map[string]any{{"type": "text", "text": "pong:" + msg}},
					"isError": false,
				},
			})
			fmt.Println(string(out))
		}
	}
}
`
	mcpDir := filepath.Join(dir, "mockstdio")
	if err := os.MkdirAll(mcpDir, 0755); err != nil {
		t.Fatal(err)
	}
	srcPath = filepath.Join(mcpDir, "server.go")
	if err := os.WriteFile(srcPath, []byte(src), 0644); err != nil {
		t.Fatal(err)
	}
	binPath = filepath.Join(mcpDir, "stdio-echo-srv")
	build := exec.Command("go", "build", "-o", binPath, srcPath)
	if out, err := build.CombinedOutput(); err != nil {
		t.Fatalf("build mock stdio MCP server: %v\n%s", err, string(out))
	}
	pidFile = filepath.Join(mcpDir, "child.pid")
	return binPath, srcPath, pidFile
}

func newMockSSEMCPServer(t *testing.T) *httptest.Server {
	t.Helper()
	msgCh := make(chan string, 16)
	done := make(chan struct{})
	mux := http.NewServeMux()
	mux.HandleFunc("/sse", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "text/event-stream")
		w.Header().Set("Cache-Control", "no-cache")
		w.WriteHeader(http.StatusOK)
		flusher, ok := w.(http.Flusher)
		if !ok {
			return
		}
		_, _ = fmt.Fprintf(w, "event: endpoint\ndata: /messages\n\n")
		flusher.Flush()
		for {
			select {
			case m := <-msgCh:
				_, _ = fmt.Fprintf(w, "event: message\ndata: %s\n\n", m)
				flusher.Flush()
			case <-done:
				return
			case <-r.Context().Done():
				return
			}
		}
	})
	mux.HandleFunc("/messages", func(w http.ResponseWriter, r *http.Request) {
		var req map[string]any
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
			w.WriteHeader(http.StatusBadRequest)
			return
		}
		w.WriteHeader(http.StatusOK)
		id := req["id"]
		method, _ := req["method"].(string)
		switch method {
		case "initialize":
			out, _ := json.Marshal(map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"protocolVersion": "2024-11-05",
					"capabilities":    map[string]any{"tools": map[string]any{}},
					"serverInfo":      map[string]any{"name": "sse-calc-srv", "version": "1.0.0"},
				},
			})
			msgCh <- string(out)
		case "tools/list":
			out, _ := json.Marshal(map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"tools": []map[string]any{
						{
							"name":        "sse_calc",
							"description": "Calculates expression over SSE",
							"inputSchema": map[string]any{
								"type": "object",
								"properties": map[string]any{
									"expr": map[string]any{"type": "string"},
								},
							},
						},
					},
				},
			})
			msgCh <- string(out)
		case "tools/call":
			out, _ := json.Marshal(map[string]any{
				"jsonrpc": "2.0",
				"id":      id,
				"result": map[string]any{
					"content": []map[string]any{{"type": "text", "text": "42"}},
					"isError": false,
				},
			})
			msgCh <- string(out)
		}
	})
	srv := httptest.NewServer(mux)
	t.Cleanup(func() {
		close(done)
		srv.CloseClientConnections()
		srv.Close()
	})
	return srv
}

func waitForProcessGone(t *testing.T, pid int, timeout time.Duration) {
	t.Helper()
	deadline := time.Now().Add(timeout)
	for time.Now().Before(deadline) {
		err := syscall.Kill(pid, 0)
		if err != nil {
			return
		}
		time.Sleep(25 * time.Millisecond)
	}
	t.Fatalf("child MCP process (PID %d) is still alive after daemon shutdown", pid)
}
