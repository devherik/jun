// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

func TestSynchronizeConfiguration_Success(t *testing.T) {
	loader := &MockConfigurationLoader{
		MCPServers: []*domain.MCPServer{
			{Name: "server-1", Transport: domain.TransportStdio, ExecutionPath: "node", Args: []string{"s1.js"}, IsActive: true},
			{Name: "server-2", Transport: domain.TransportSSE, ExecutionPath: "", Args: []string{}, IsActive: false},
		},
		LLMProviders: []*domain.LLMProviderConfig{
			{ID: "provider-1", Provider: domain.ProviderGemini, APIKey: "key-1", IsActive: true},
		},
	}
	serverRepo := NewMockMCPServerRepository()
	providerRepo := NewMockLLMProviderRepository()
	serverMgr := NewMockMCPServerManager()

	// Pretend server-2 was somehow running and needs to be stopped
	_ = serverMgr.StartServer(context.Background(), &domain.MCPServer{Name: "server-2"})

	uc := usecase.NewSynchronizeConfigurationUseCase(loader, serverRepo, providerRepo, serverMgr)

	err := uc.Execute(context.Background())
	if err != nil {
		t.Fatalf("expected no error, got %v", err)
	}

	// Verify server-1 saved and running
	s1, err := serverRepo.GetServer(context.Background(), "server-1")
	if err != nil {
		t.Fatalf("expected server-1 in repo: %v", err)
	}
	if !s1.IsActive {
		t.Error("expected server-1 to be active in repository")
	}
	running, _ := serverMgr.GetRunningServers(context.Background())
	if !contains(running, "server-1") {
		t.Error("expected server-1 to be running in server manager")
	}

	// Verify server-2 saved but stopped
	s2, err := serverRepo.GetServer(context.Background(), "server-2")
	if err != nil {
		t.Fatalf("expected server-2 in repo: %v", err)
	}
	if s2.IsActive {
		t.Error("expected server-2 to be inactive in repository")
	}
	if contains(running, "server-2") {
		t.Error("expected server-2 to NOT be running in server manager")
	}

	// Verify provider-1 saved
	p1, err := providerRepo.GetProvider(context.Background(), "provider-1")
	if err != nil {
		t.Fatalf("expected provider-1 in repo: %v", err)
	}
	if p1.APIKey != "key-1" {
		t.Errorf("expected key-1, got %q", p1.APIKey)
	}
}

func TestSynchronizeConfiguration_PlaceholderKeepsStoredKey(t *testing.T) {
	loader := &MockConfigurationLoader{
		LLMProviders: []*domain.LLMProviderConfig{
			{ID: "fresh-id", Provider: domain.ProviderGemini, APIKey: "YOUR_GEMINI_API_KEY_HERE", IsActive: true},
		},
	}
	providerRepo := NewMockLLMProviderRepository()
	providerRepo.Providers["stored-id"] = &domain.LLMProviderConfig{
		ID: "stored-id", Provider: domain.ProviderGemini, APIKey: "real-stored-key", IsActive: true,
	}

	uc := usecase.NewSynchronizeConfigurationUseCase(loader, NewMockMCPServerRepository(), providerRepo, NewMockMCPServerManager())
	if err := uc.Execute(context.Background()); err != nil {
		t.Fatalf("expected no error, got %v", err)
	}

	p, err := providerRepo.GetProvider(context.Background(), "stored-id")
	if err != nil {
		t.Fatalf("expected stored provider to remain: %v", err)
	}
	if p.APIKey != "real-stored-key" {
		t.Errorf("expected stored key to be preserved, got %q", p.APIKey)
	}
}

func TestSynchronizeConfiguration_PlaceholderNeverPersistedAsKey(t *testing.T) {
	tests := []struct {
		name     string
		existing *domain.LLMProviderConfig
	}{
		{name: "existing provider without key", existing: &domain.LLMProviderConfig{ID: "seed-id", Provider: domain.ProviderGemini}},
		{name: "empty repository", existing: nil},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			loader := &MockConfigurationLoader{
				LLMProviders: []*domain.LLMProviderConfig{
					{ID: "fresh-id", Provider: domain.ProviderGemini, APIKey: "YOUR_GEMINI_API_KEY_HERE", IsActive: true},
				},
			}
			providerRepo := NewMockLLMProviderRepository()
			if tt.existing != nil {
				providerRepo.Providers[tt.existing.ID] = tt.existing
			}

			uc := usecase.NewSynchronizeConfigurationUseCase(loader, NewMockMCPServerRepository(), providerRepo, NewMockMCPServerManager())
			if err := uc.Execute(context.Background()); err != nil {
				t.Fatalf("expected no error, got %v", err)
			}

			for _, p := range providerRepo.Providers {
				if p.APIKey != "" {
					t.Errorf("expected placeholder to be stored as empty key, got %q", p.APIKey)
				}
			}
		})
	}
}

func TestSynchronizeConfiguration_TerminateDecommissioned(t *testing.T) {
	loader := &MockConfigurationLoader{
		MCPServers: []*domain.MCPServer{
			{Name: "server-active", Transport: domain.TransportStdio, IsActive: true},
			// server-old is missing from config
		},
	}
	serverRepo := NewMockMCPServerRepository()
	providerRepo := NewMockLLMProviderRepository()
	serverMgr := NewMockMCPServerManager()

	// Setup decommissioned server state in repo and manager
	oldServer := &domain.MCPServer{Name: "server-old", Transport: domain.TransportStdio, IsActive: true}
	_ = serverRepo.SaveServer(context.Background(), oldServer)
	_ = serverMgr.StartServer(context.Background(), oldServer)

	uc := usecase.NewSynchronizeConfigurationUseCase(loader, serverRepo, providerRepo, serverMgr)

	err := uc.Execute(context.Background())
	if err != nil {
		t.Fatalf("expected no error, got %v", err)
	}

	// server-old should be stopped and deleted
	running, _ := serverMgr.GetRunningServers(context.Background())
	if contains(running, "server-old") {
		t.Error("expected decommissioned server-old to be stopped")
	}
	_, err = serverRepo.GetServer(context.Background(), "server-old")
	if err == nil {
		t.Error("expected decommissioned server-old to be deleted from repository")
	}
}

func contains(arr []string, val string) bool {
	for _, x := range arr {
		if x == val {
			return true
		}
	}
	return false
}

func TestSynchronizeConfiguration_KeyWithSurroundingWhitespaceIsNotAPlaceholder(t *testing.T) {
	// A key pasted with a leading space used to count as a placeholder: the new key was silently
	// dropped and the old one kept.
	loader := &MockConfigurationLoader{
		LLMProviders: []*domain.LLMProviderConfig{
			{ID: "fresh-id", Provider: domain.ProviderGemini, APIKey: "  new-real-key \n", IsActive: true},
		},
	}
	providerRepo := NewMockLLMProviderRepository()
	providerRepo.Providers["stored-id"] = &domain.LLMProviderConfig{
		ID: "stored-id", Provider: domain.ProviderGemini, APIKey: "old-key", IsActive: true,
	}

	uc := usecase.NewSynchronizeConfigurationUseCase(loader, NewMockMCPServerRepository(), providerRepo, NewMockMCPServerManager())
	if err := uc.Execute(context.Background()); err != nil {
		t.Fatalf("Execute: %v", err)
	}

	if got := providerRepo.Providers["stored-id"].APIKey; got != "new-real-key" {
		t.Errorf("expected the new key (trimmed), got %q", got)
	}
}
