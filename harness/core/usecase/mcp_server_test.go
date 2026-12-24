// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

func TestManageMCPServer_SaveServer_Active(t *testing.T) {
	ctx := context.Background()
	serverRepo := NewMockMCPServerRepository()
	serverMgr := NewMockMCPServerManager()
	providerRepo := NewMockLLMProviderRepository()
	configWriter := NewMockConfigurationWriter()

	uc := usecase.NewManageMCPServerUseCase(serverRepo, serverMgr, providerRepo, configWriter)

	server := &domain.MCPServer{
		Name:          "github",
		Transport:     domain.TransportStdio,
		ExecutionPath: "npx",
		Args:          []string{"-y", "@modelcontextprotocol/server-github"},
		IsActive:      true,
		TrustStatus:   domain.TrustTrusted,
	}

	if err := uc.SaveServer(ctx, server); err != nil {
		t.Fatalf("expected no error, got: %v", err)
	}

	// Verify saved in repository
	saved, err := serverRepo.GetServer(ctx, "github")
	if err != nil {
		t.Fatalf("expected server in repo: %v", err)
	}
	if !saved.IsActive {
		t.Error("expected server to be active in repo")
	}

	// Verify started in manager
	running, _ := serverMgr.GetRunningServers(ctx)
	if !contains(running, "github") {
		t.Error("expected server to be running in server manager")
	}

	// Verify persisted via configuration writer
	if configWriter.SaveCallCount != 1 {
		t.Errorf("expected 1 call to SaveConfig, got %d", configWriter.SaveCallCount)
	}
	if len(configWriter.SavedServers) != 1 || configWriter.SavedServers[0].Name != "github" {
		t.Errorf("unexpected saved servers in config: %+v", configWriter.SavedServers)
	}
}

func TestManageMCPServer_SaveServer_Inactive(t *testing.T) {
	ctx := context.Background()
	serverRepo := NewMockMCPServerRepository()
	serverMgr := NewMockMCPServerManager()
	providerRepo := NewMockLLMProviderRepository()
	configWriter := NewMockConfigurationWriter()

	// Pre-start server
	_ = serverMgr.StartServer(ctx, &domain.MCPServer{Name: "github"})

	uc := usecase.NewManageMCPServerUseCase(serverRepo, serverMgr, providerRepo, configWriter)

	server := &domain.MCPServer{
		Name:          "github",
		Transport:     domain.TransportStdio,
		ExecutionPath: "npx",
		Args:          []string{"-y", "@modelcontextprotocol/server-github"},
		IsActive:      false,
		TrustStatus:   domain.TrustTrusted,
	}

	if err := uc.SaveServer(ctx, server); err != nil {
		t.Fatalf("expected no error, got: %v", err)
	}

	// Verify stopped in manager
	running, _ := serverMgr.GetRunningServers(ctx)
	if contains(running, "github") {
		t.Error("expected server to NOT be running in server manager")
	}

	if configWriter.SaveCallCount != 1 {
		t.Errorf("expected 1 call to SaveConfig, got %d", configWriter.SaveCallCount)
	}
}

func TestManageMCPServer_SaveServer_Validation(t *testing.T) {
	ctx := context.Background()
	serverRepo := NewMockMCPServerRepository()
	serverMgr := NewMockMCPServerManager()
	providerRepo := NewMockLLMProviderRepository()
	configWriter := NewMockConfigurationWriter()

	uc := usecase.NewManageMCPServerUseCase(serverRepo, serverMgr, providerRepo, configWriter)

	tests := []struct {
		name    string
		server  *domain.MCPServer
		wantErr string
	}{
		{
			name:    "nil server",
			server:  nil,
			wantErr: "server cannot be nil",
		},
		{
			name: "empty name",
			server: &domain.MCPServer{
				Name:          "",
				Transport:     domain.TransportStdio,
				ExecutionPath: "node",
			},
			wantErr: "server name cannot be empty",
		},
		{
			name: "invalid transport",
			server: &domain.MCPServer{
				Name:          "test",
				Transport:     "INVALID",
				ExecutionPath: "node",
			},
			wantErr: "invalid transport",
		},
		{
			name: "empty stdio execution path",
			server: &domain.MCPServer{
				Name:          "test",
				Transport:     domain.TransportStdio,
				ExecutionPath: "",
			},
			wantErr: "execution_path cannot be empty",
		},
		{
			name: "invalid sse url",
			server: &domain.MCPServer{
				Name:          "test",
				Transport:     domain.TransportSSE,
				ExecutionPath: "not-a-url",
			},
			wantErr: "valid absolute HTTP/HTTPS URL",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			err := uc.SaveServer(ctx, tt.server)
			if err == nil {
				t.Fatalf("expected error containing %q, got nil", tt.wantErr)
			}
		})
	}
}

func TestManageMCPServer_DeleteServer(t *testing.T) {
	ctx := context.Background()
	serverRepo := NewMockMCPServerRepository()
	serverMgr := NewMockMCPServerManager()
	providerRepo := NewMockLLMProviderRepository()
	configWriter := NewMockConfigurationWriter()

	server := &domain.MCPServer{Name: "to-delete", Transport: domain.TransportStdio, ExecutionPath: "node", IsActive: true}
	_ = serverRepo.SaveServer(ctx, server)
	_ = serverMgr.StartServer(ctx, server)

	uc := usecase.NewManageMCPServerUseCase(serverRepo, serverMgr, providerRepo, configWriter)

	if err := uc.DeleteServer(ctx, "to-delete"); err != nil {
		t.Fatalf("expected no error, got: %v", err)
	}

	// Verify deleted from repo
	_, err := serverRepo.GetServer(ctx, "to-delete")
	if err == nil {
		t.Error("expected server to be deleted from repo")
	}

	// Verify stopped in manager
	running, _ := serverMgr.GetRunningServers(ctx)
	if contains(running, "to-delete") {
		t.Error("expected server to be stopped in manager")
	}

	// Verify config writer updated
	if configWriter.SaveCallCount != 1 {
		t.Errorf("expected 1 call to SaveConfig, got %d", configWriter.SaveCallCount)
	}
	if len(configWriter.SavedServers) != 0 {
		t.Errorf("expected 0 servers in config, got %d", len(configWriter.SavedServers))
	}
}

func TestManageMCPServer_TrustServer(t *testing.T) {
	ctx := context.Background()
	serverRepo := NewMockMCPServerRepository()
	serverMgr := NewMockMCPServerManager()
	providerRepo := NewMockLLMProviderRepository()
	configWriter := NewMockConfigurationWriter()

	server := &domain.MCPServer{
		Name:          "postgres",
		Transport:     domain.TransportStdio,
		ExecutionPath: "npx",
		IsActive:      true,
		TrustStatus:   domain.TrustPendingAudit,
	}
	_ = serverRepo.SaveServer(ctx, server)

	uc := usecase.NewManageMCPServerUseCase(serverRepo, serverMgr, providerRepo, configWriter)

	// 1. Trust server -> should start since active
	if err := uc.TrustServer(ctx, "postgres", domain.TrustTrusted); err != nil {
		t.Fatalf("expected no error trusting server: %v", err)
	}

	s, _ := serverRepo.GetServer(ctx, "postgres")
	if s.TrustStatus != domain.TrustTrusted {
		t.Errorf("expected trust status TRUSTED, got %s", s.TrustStatus)
	}
	running, _ := serverMgr.GetRunningServers(ctx)
	if !contains(running, "postgres") {
		t.Error("expected postgres to be running after being trusted")
	}

	// 2. Block server -> should stop
	if err := uc.TrustServer(ctx, "postgres", domain.TrustBlocked); err != nil {
		t.Fatalf("expected no error blocking server: %v", err)
	}
	s, _ = serverRepo.GetServer(ctx, "postgres")
	if s.TrustStatus != domain.TrustBlocked {
		t.Errorf("expected trust status BLOCKED, got %s", s.TrustStatus)
	}
	running, _ = serverMgr.GetRunningServers(ctx)
	if contains(running, "postgres") {
		t.Error("expected postgres to be stopped after being blocked")
	}
}

func TestManageMCPServer_MetadataValidationAndMaskReconciliation(t *testing.T) {
	ctx := context.Background()
	serverRepo := NewMockMCPServerRepository()
	serverMgr := NewMockMCPServerManager()
	providerRepo := NewMockLLMProviderRepository()
	configWriter := NewMockConfigurationWriter()

	uc := usecase.NewManageMCPServerUseCase(serverRepo, serverMgr, providerRepo, configWriter)

	// 1. Blocked environment variables (e.g. LD_PRELOAD, NODE_OPTIONS) must be rejected.
	for _, blocked := range []string{"LD_PRELOAD", "NODE_OPTIONS", "DYLD_INSERT_LIBRARIES"} {
		err := uc.SaveServer(ctx, &domain.MCPServer{
			Name:          "unsafe-env",
			Transport:     domain.TransportStdio,
			ExecutionPath: "npx",
			Env:           map[string]string{blocked: "/tmp/evil"},
		})
		if err == nil {
			t.Errorf("expected SaveServer to reject blocked env key %q, got nil", blocked)
		}
	}

	// 2. Blocked HTTP headers (e.g. Host, Content-Length, CRLF) must be rejected.
	for _, blocked := range []string{"Host", "Content-Length", "X-Bad\r\nInjected"} {
		err := uc.SaveServer(ctx, &domain.MCPServer{
			Name:          "unsafe-hdr",
			Transport:     domain.TransportSSE,
			ExecutionPath: "https://mcp.example.com/sse",
			Headers:       map[string]string{blocked: "val"},
		})
		if err == nil {
			t.Errorf("expected SaveServer to reject blocked header key %q, got nil", blocked)
		}
	}

	// 3. Save a valid server with Env and Headers, trust it, then re-save with masked values:
	//    masked secrets must be reconciled back to plaintext and TRUSTED status preserved.
	const rawToken = "ghp_1234567890abcdef9876"
	const rawAuth = "Bearer secret_jwt_token_5432"
	initial := &domain.MCPServer{
		Name:          "github",
		Transport:     domain.TransportStdio,
		ExecutionPath: "npx",
		Args:          []string{"-y", "@modelcontextprotocol/server-github"},
		Env:           map[string]string{"GITHUB_PERSONAL_ACCESS_TOKEN": rawToken},
		Headers:       map[string]string{"Authorization": rawAuth},
		IsActive:      false,
		TrustStatus:   domain.TrustTrusted,
	}
	_ = serverRepo.SaveServer(ctx, initial)

	resaveMasked := &domain.MCPServer{
		Name:          "github",
		Transport:     domain.TransportStdio,
		ExecutionPath: "npx",
		Args:          []string{"-y", "@modelcontextprotocol/server-github"},
		Env:           map[string]string{"GITHUB_PERSONAL_ACCESS_TOKEN": usecase.MaskAPIKey(rawToken)},
		Headers:       map[string]string{"Authorization": usecase.MaskAPIKey(rawAuth)},
		IsActive:      true,
	}
	if err := uc.SaveServer(ctx, resaveMasked); err != nil {
		t.Fatalf("SaveServer with valid masked secrets failed: %v", err)
	}

	stored, _ := serverRepo.GetServer(ctx, "github")
	if stored.Env["GITHUB_PERSONAL_ACCESS_TOKEN"] != rawToken {
		t.Errorf("expected stored Env token %q to be preserved after masked save, got %q", rawToken, stored.Env["GITHUB_PERSONAL_ACCESS_TOKEN"])
	}
	if stored.Headers["Authorization"] != rawAuth {
		t.Errorf("expected stored Authorization header %q to be preserved after masked save, got %q", rawAuth, stored.Headers["Authorization"])
	}
	if stored.TrustStatus != domain.TrustTrusted {
		t.Errorf("expected TrustStatus to remain TRUSTED when command and reconciled Env are unchanged, got %s", stored.TrustStatus)
	}

	// 4. Tampered masked value must be rejected with ErrInvalidMaskedKey.
	tampered := &domain.MCPServer{
		Name:          "github",
		Transport:     domain.TransportStdio,
		ExecutionPath: "npx",
		Args:          []string{"-y", "@modelcontextprotocol/server-github"},
		Env:           map[string]string{"GITHUB_PERSONAL_ACCESS_TOKEN": "••••••••0000"},
	}
	if err := uc.SaveServer(ctx, tampered); err == nil {
		t.Errorf("expected tampered masked env secret to fail, got nil")
	}

	// 5. Changing Env to a new plaintext token on a TRUSTED STDIO server resets trust to PENDING_AUDIT.
	changedEnv := &domain.MCPServer{
		Name:          "github",
		Transport:     domain.TransportStdio,
		ExecutionPath: "npx",
		Args:          []string{"-y", "@modelcontextprotocol/server-github"},
		Env:           map[string]string{"GITHUB_PERSONAL_ACCESS_TOKEN": "ghp_brand_new_token_1111"},
		IsActive:      false,
	}
	if err := uc.SaveServer(ctx, changedEnv); err != nil {
		t.Fatalf("SaveServer with new plaintext token failed: %v", err)
	}
	storedAfterChange, _ := serverRepo.GetServer(ctx, "github")
	if storedAfterChange.TrustStatus != domain.TrustPendingAudit {
		t.Errorf("expected TrustStatus to reset to PENDING_AUDIT after Env change, got %s", storedAfterChange.TrustStatus)
	}
}
