// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite_test

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/infrastructure/persistence/sqlite"
	"github.com/devherik/jun/harness/infrastructure/security"
)

func TestSqlitePersistence(t *testing.T) {
	// Set up DBManager with an in-memory database path.
	manager, err := sqlite.NewDBManager(":memory:")
	if err != nil {
		t.Fatalf("failed to initialize db manager: %v", err)
	}
	defer manager.Close()

	db := manager.SQLDB()

	// 1. Test SessionRepository
	t.Run("SessionRepository", func(t *testing.T) {
		repo := sqlite.NewSessionRepository(db)
		ctx := context.Background()

		sessionID := "11111111-2222-3333-4444-555555555555"
		now := time.Now().Truncate(time.Second)
		s := &domain.ChatSession{
			ID:                   sessionID,
			Title:                "Initial Title",
			CreatedAt:            now,
			SystemPromptOverride: "Override prompt",
		}

		// Create
		if err := repo.CreateSession(ctx, s); err != nil {
			t.Fatalf("failed to create session: %v", err)
		}

		// Get
		got, err := repo.GetSession(ctx, sessionID)
		if err != nil {
			t.Fatalf("failed to get session: %v", err)
		}
		if got.Title != s.Title || got.SystemPromptOverride != s.SystemPromptOverride {
			t.Errorf("expected session %+v, got %+v", s, got)
		}

		// Get non-existent
		_, err = repo.GetSession(ctx, "nonexistent-id-must-be-length-36--")
		if !errors.Is(err, domain.ErrSessionNotFound) {
			t.Errorf("expected ErrSessionNotFound, got %v", err)
		}

		// Save and Get Messages
		msg1 := &domain.Message{
			ID:        "a1111111-2222-3333-4444-555555555555",
			SessionID: sessionID,
			Sender:    domain.SenderUser,
			Content:   "Hello World",
			CreatedAt: now.Add(time.Second),
		}
		if err := repo.SaveMessage(ctx, msg1); err != nil {
			t.Fatalf("failed to save message: %v", err)
		}

		msgs, err := repo.GetSessionMessages(ctx, sessionID)
		if err != nil {
			t.Fatalf("failed to get messages: %v", err)
		}
		if len(msgs) != 1 || msgs[0].Content != "Hello World" {
			t.Errorf("unexpected message history: %+v", msgs)
		}

		// List
		list, err := repo.ListSessions(ctx)
		if err != nil {
			t.Fatalf("failed to list sessions: %v", err)
		}
		if len(list) != 1 || list[0].ID != sessionID {
			t.Errorf("unexpected session list: %+v", list)
		}

		// Update Session Title
		if err := repo.UpdateSessionTitle(ctx, sessionID, "Updated Title"); err != nil {
			t.Fatalf("failed to update session title: %v", err)
		}
		updatedSess, err := repo.GetSession(ctx, sessionID)
		if err != nil {
			t.Fatalf("failed to get updated session: %v", err)
		}
		if updatedSess.Title != "Updated Title" {
			t.Errorf("expected updated title 'Updated Title', got %q", updatedSess.Title)
		}

		// Delete
		if err := repo.DeleteSession(ctx, sessionID); err != nil {
			t.Fatalf("failed to delete session: %v", err)
		}
		_, err = repo.GetSession(ctx, sessionID)
		if !errors.Is(err, domain.ErrSessionNotFound) {
			t.Errorf("expected ErrSessionNotFound after deletion, got %v", err)
		}
	})

	// 2. Test LLMProviderRepository with Secret Encryption
	t.Run("LLMProviderRepository", func(t *testing.T) {
		encryptor, err := security.NewAESSecretEncryptorFromKey("test-secret-key-32-bytes-long!!")
		if err != nil {
			t.Fatalf("failed to create encryptor: %v", err)
		}
		repo := sqlite.NewLLMProviderRepository(db, encryptor)
		ctx := context.Background()

		p1 := &domain.LLMProviderConfig{
			ID:       "10000000-0000-0000-0000-000000000001",
			Provider: domain.ProviderGemini,
			APIKey:   "gemini-super-secret-key",
			BaseURL:  "https://api.gemini.com",
			IsActive: true,
		}
		p2 := &domain.LLMProviderConfig{
			ID:       "10000000-0000-0000-0000-000000000002",
			Provider: domain.ProviderOpenAI,
			APIKey:   "openai-super-secret-key",
			IsActive: false,
		}

		if err := repo.SaveProvider(ctx, p1); err != nil {
			t.Fatalf("failed to save provider 1: %v", err)
		}
		if err := repo.SaveProvider(ctx, p2); err != nil {
			t.Fatalf("failed to save provider 2: %v", err)
		}

		// Verify API Key in raw SQLite database is encrypted (not plaintext)
		var rawStoredAPIKey string
		err = db.QueryRow("SELECT api_key FROM llm_providers WHERE id = ?", p1.ID).Scan(&rawStoredAPIKey)
		if err != nil {
			t.Fatalf("failed to query raw api_key from database: %v", err)
		}
		if rawStoredAPIKey == "gemini-super-secret-key" {
			t.Errorf("expected API key in database to be encrypted ciphertext, got plaintext")
		}

		// Check Active and ensure decrypted properly
		active, err := repo.GetActiveProvider(ctx)
		if err != nil {
			t.Fatalf("failed to get active provider: %v", err)
		}
		if active.ID != p1.ID {
			t.Errorf("expected active provider %s, got %s", p1.ID, active.ID)
		}
		if active.APIKey != "gemini-super-secret-key" {
			t.Errorf("expected decrypted API key %q, got %q", "gemini-super-secret-key", active.APIKey)
		}

		// Make provider 2 active, should deactivate provider 1
		p2.IsActive = true
		if err := repo.SaveProvider(ctx, p2); err != nil {
			t.Fatalf("failed to save provider 2 as active: %v", err)
		}

		active, err = repo.GetActiveProvider(ctx)
		if err != nil {
			t.Fatalf("failed to get active provider: %v", err)
		}
		if active.ID != p2.ID {
			t.Errorf("expected active provider %s after update, got %s", p2.ID, active.ID)
		}
		if active.APIKey != "openai-super-secret-key" {
			t.Errorf("expected decrypted API key %q, got %q", "openai-super-secret-key", active.APIKey)
		}

		// Verify provider 1 was deactivated
		gotP1, err := repo.GetProvider(ctx, p1.ID)
		if err != nil {
			t.Fatalf("failed to get provider 1: %v", err)
		}
		if gotP1.IsActive {
			t.Error("expected provider 1 to be deactivated")
		}

		// List
		list, err := repo.ListProviders(ctx)
		if err != nil {
			t.Fatalf("failed to list providers: %v", err)
		}
		if len(list) != 5 {
			t.Errorf("expected 5 providers, got %d", len(list))
		}
	})

	// 3. Test MCPServerRepository
	t.Run("MCPServerRepository", func(t *testing.T) {
		encryptor, err := security.NewAESSecretEncryptorFromKey("test-secret-key-32-bytes-long!!")
		if err != nil {
			t.Fatalf("failed to create encryptor: %v", err)
		}
		repo := sqlite.NewMCPServerRepository(db).WithEncryptor(encryptor)
		ctx := context.Background()

		server := &domain.MCPServer{
			Name:          "filesystem",
			Transport:     domain.TransportStdio,
			ExecutionPath: "npx",
			Args:          []string{"-y", "@modelcontextprotocol/server-filesystem", "/temp"},
			Env:           map[string]string{"GITHUB_TOKEN": "ghp_super_secret_token_9999"},
			Headers:       map[string]string{"Authorization": "Bearer super_secret_jwt_8888"},
			IsActive:      true,
		}

		if err := repo.SaveServer(ctx, server); err != nil {
			t.Fatalf("failed to save mcp server: %v", err)
		}

		var rawEnv, rawHeaders string
		if err := db.QueryRow("SELECT env, headers FROM mcp_servers WHERE name = 'filesystem';").Scan(&rawEnv, &rawHeaders); err != nil {
			t.Fatalf("failed to read raw env/headers columns: %v", err)
		}
		if strings.Contains(rawEnv, "ghp_super_secret_token_9999") {
			t.Errorf("expected env secret to be encrypted at rest in SQLite, got %q", rawEnv)
		}
		if strings.Contains(rawHeaders, "super_secret_jwt_8888") {
			t.Errorf("expected headers secret to be encrypted at rest in SQLite, got %q", rawHeaders)
		}

		got, err := repo.GetServer(ctx, "filesystem")
		if err != nil {
			t.Fatalf("failed to get mcp server: %v", err)
		}
		if got.Name != server.Name || len(got.Args) != len(server.Args) || got.Args[2] != server.Args[2] {
			t.Errorf("expected server %+v, got %+v", server, got)
		}
		if got.Env["GITHUB_TOKEN"] != "ghp_super_secret_token_9999" {
			t.Errorf("expected decrypted Env token, got %q", got.Env["GITHUB_TOKEN"])
		}
		if got.Headers["Authorization"] != "Bearer super_secret_jwt_8888" {
			t.Errorf("expected decrypted Authorization header, got %q", got.Headers["Authorization"])
		}

		list, err := repo.ListServers(ctx)
		if err != nil {
			t.Fatalf("failed to list mcp servers: %v", err)
		}
		if len(list) != 1 || list[0].Name != server.Name || list[0].Env["GITHUB_TOKEN"] != "ghp_super_secret_token_9999" {
			t.Errorf("unexpected server list: %+v", list)
		}
	})

	// 4. Test TelemetryRepository
	t.Run("TelemetryRepository", func(t *testing.T) {
		repo := sqlite.NewTelemetryRepository(db)
		ctx := context.Background()

		sessionID := "22222222-3333-4444-5555-666666666666"
		llmCallID := "33333333-4444-5555-6666-777777777777"
		now := time.Now().Truncate(time.Second)

		// Create mock session to satisfy foreign keys
		sessionRepo := sqlite.NewSessionRepository(db)
		_ = sessionRepo.CreateSession(ctx, &domain.ChatSession{ID: sessionID, Title: "TelemetrySession"})

		llmCall := &domain.LLMCallTelemetry{
			ID:               llmCallID,
			SessionID:        sessionID,
			Model:            "gemini-1.5-pro",
			PromptTokens:     100,
			CompletionTokens: 50,
			TotalTokens:      150,
			DurationMs:       1200,
			CreatedAt:        now,
		}

		if err := repo.LogLLMCall(ctx, llmCall); err != nil {
			t.Fatalf("failed to log llm call: %v", err)
		}

		llmCall2 := &domain.LLMCallTelemetry{
			ID:               "33333333-3333-3333-3333-333333333333",
			SessionID:        sessionID,
			Model:            "gemini-1.5-pro",
			PromptTokens:     200,
			CompletionTokens: 100,
			TotalTokens:      300,
			DurationMs:       800,
			CreatedAt:        now.Add(time.Second),
		}
		if err := repo.LogLLMCall(ctx, llmCall2); err != nil {
			t.Fatalf("failed to log second llm call: %v", err)
		}

		toolCall := &domain.ToolCallTelemetry{
			ID:         "44444444-5555-6666-7777-888888888888",
			SessionID:  sessionID,
			LLMCallID:  llmCallID,
			ToolName:   "search_web",
			Arguments:  `{"query":"antigravity"}`,
			Status:     domain.StatusSuccess,
			DurationMs: 450,
			CreatedAt:  now.Add(time.Second),
		}

		if err := repo.LogToolCall(ctx, toolCall); err != nil {
			t.Fatalf("failed to log tool call: %v", err)
		}

		// Retrieve LLM Calls (must return token and duration sum by model)
		calls, err := repo.GetLLMCalls(ctx, sessionID)
		if err != nil {
			t.Fatalf("failed to get llm calls: %v", err)
		}
		if len(calls) != 1 {
			t.Fatalf("expected 1 aggregated model row, got %d", len(calls))
		}
		if calls[0].Model != "gemini-1.5-pro" {
			t.Errorf("expected model 'gemini-1.5-pro', got %s", calls[0].Model)
		}
		if calls[0].PromptTokens != 300 || calls[0].CompletionTokens != 150 || calls[0].TotalTokens != 450 {
			t.Errorf("unexpected token sum: prompt=%d, completion=%d, total=%d", calls[0].PromptTokens, calls[0].CompletionTokens, calls[0].TotalTokens)
		}
		if calls[0].DurationMs != 2000 {
			t.Errorf("expected duration sum 2000, got %d", calls[0].DurationMs)
		}

		// Retrieve Tool Calls
		tools, err := repo.GetToolCalls(ctx, sessionID)
		if err != nil {
			t.Fatalf("failed to get tool calls: %v", err)
		}
		if len(tools) != 1 || tools[0].ToolName != "search_web" {
			t.Errorf("unexpected tool calls: %+v", tools)
		}

		// Retrieve Tool Calls by LLM Call
		toolsByCall, err := repo.GetToolCallsByLLMCall(ctx, llmCallID)
		if err != nil {
			t.Fatalf("failed to get tool calls by llm call: %v", err)
		}
		if len(toolsByCall) != 1 || toolsByCall[0].ID != toolCall.ID {
			t.Errorf("unexpected tool calls by llm call: %+v", toolsByCall)
		}

		// Insert telemetry for a second session to test all-session (empty sessionID) queries
		sessionID2 := "bbbbbbbb-2222-2222-2222-bbbbbbbbbbbb"
		if err := sessionRepo.CreateSession(ctx, &domain.ChatSession{
			ID:                   sessionID2,
			Title:                "Second Session",
			CreatedAt:            now,
			SystemPromptOverride: "",
		}); err != nil {
			t.Fatalf("failed to create second session: %v", err)
		}

		llmCallSession2 := &domain.LLMCallTelemetry{
			ID:               "55555555-5555-5555-5555-555555555555",
			SessionID:        sessionID2,
			Model:            "gemini-2.0-flash",
			PromptTokens:     50,
			CompletionTokens: 25,
			TotalTokens:      75,
			DurationMs:       300,
			CreatedAt:        now.Add(2 * time.Second),
		}
		if err := repo.LogLLMCall(ctx, llmCallSession2); err != nil {
			t.Fatalf("failed to log session 2 llm call: %v", err)
		}

		toolCallSession2 := &domain.ToolCallTelemetry{
			ID:         "66666666-6666-6666-6666-666666666666",
			SessionID:  sessionID2,
			LLMCallID:  llmCallSession2.ID,
			ToolName:   "read_file",
			Arguments:  `{"path":"/tmp/test"}`,
			Status:     domain.StatusSuccess,
			DurationMs: 120,
			CreatedAt:  now.Add(2 * time.Second),
		}
		if err := repo.LogToolCall(ctx, toolCallSession2); err != nil {
			t.Fatalf("failed to log session 2 tool call: %v", err)
		}

		// Querying with empty sessionID ("") must return telemetry across all sessions
		allLLMCalls, err := repo.GetLLMCalls(ctx, "")
		if err != nil {
			t.Fatalf("failed to get all llm calls: %v", err)
		}
		// Expect 2 model rows: "gemini-1.5-pro" and "gemini-2.0-flash"
		if len(allLLMCalls) != 2 {
			t.Fatalf("expected 2 model rows for all sessions, got %d", len(allLLMCalls))
		}

		allTools, err := repo.GetToolCalls(ctx, "")
		if err != nil {
			t.Fatalf("failed to get all tool calls: %v", err)
		}
		// Expect 2 tool calls: search_web from session 1 and read_file from session 2
		if len(allTools) != 2 {
			t.Fatalf("expected 2 tool calls across all sessions, got %d", len(allTools))
		}
	})
}
