// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package config_test

import (
	"context"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/infrastructure/config"
)

func TestFileConfigLoader_AutoGenerateTemplate(t *testing.T) {
	tmpDir := t.TempDir()

	filePath := filepath.Join(tmpDir, "config.json")
	loader := config.NewFileConfigLoader(filePath)
	ctx := context.Background()

	// Loading when file does not exist should trigger auto-generation and return parsed default data
	servers, providers, err := loader.LoadConfig(ctx)
	if err != nil {
		t.Fatalf("expected no error on missing config load, got %v", err)
	}

	// Verify template file was actually created on disk
	if _, err := os.Stat(filePath); os.IsNotExist(err) {
		t.Error("expected config.json template to be written to disk")
	}

	if len(servers) != 1 || servers[0].Name != "filesystem" {
		t.Errorf("unexpected auto-generated servers list: %+v", servers)
	}
	// A fresh install must not download and run an npm package on first boot, pointed at a
	// placeholder directory, before the user has looked at the configuration (SEC-6).
	if len(servers) == 1 && servers[0].IsActive {
		t.Error("the template's example MCP server must be inactive")
	}

	if len(providers) != 1 || providers[0].Provider != domain.ProviderGemini {
		t.Errorf("unexpected auto-generated providers list: %+v", providers)
	}
}

func TestFileConfigLoader_ValidConfig(t *testing.T) {
	tmpDir := t.TempDir()

	filePath := filepath.Join(tmpDir, "config.json")
	validJSON := `{
		"mcp_servers": [
			{
				"name": "my-mcp",
				"transport": "stdio",
				"execution_path": "node",
				"args": ["a.js"],
				"is_active": true
			}
		],
		"llm_providers": [
			{
				"provider": "gemini",
				"api_key": "my-key",
				"is_active": true
			}
		]
	}`

	if err := os.WriteFile(filePath, []byte(validJSON), 0644); err != nil {
		t.Fatalf("failed to write test config file: %v", err)
	}

	loader := config.NewFileConfigLoader(filePath)
	servers, providers, err := loader.LoadConfig(context.Background())
	if err != nil {
		t.Fatalf("expected valid config to load, got %v", err)
	}

	if len(servers) != 1 || servers[0].Name != "my-mcp" || servers[0].Transport != domain.TransportStdio {
		t.Errorf("unexpected parsed server properties: %+v", servers)
	}

	if len(providers) != 1 || providers[0].Provider != domain.ProviderGemini || providers[0].APIKey != "my-key" {
		t.Errorf("unexpected parsed provider properties: %+v", providers)
	}
}

func TestFileConfigLoader_InvalidJSON(t *testing.T) {
	tmpDir := t.TempDir()

	filePath := filepath.Join(tmpDir, "config.json")
	badJSON := `{ "mcp_servers": [` // Unclosed syntax

	if err := os.WriteFile(filePath, []byte(badJSON), 0644); err != nil {
		t.Fatalf("failed to write bad config file: %v", err)
	}

	loader := config.NewFileConfigLoader(filePath)
	_, _, err := loader.LoadConfig(context.Background())
	if err == nil {
		t.Error("expected syntax error on malformed JSON load, got nil")
	}
}

func TestFileConfigLoader_ValidationRules(t *testing.T) {
	tests := []struct {
		name    string
		content string
		wantErr string
	}{
		{
			name: "empty MCP name",
			content: `{
				"mcp_servers": [{ "name": " ", "transport": "STDIO", "execution_path": "node" }]
			}`,
			wantErr: "mcp server name cannot be empty",
		},
		{
			name: "invalid MCP transport",
			content: `{
				"mcp_servers": [{ "name": "s1", "transport": "WEBSOCKET", "execution_path": "node" }]
			}`,
			wantErr: "invalid transport type",
		},
		{
			name: "empty STDIO execution path",
			content: `{
				"mcp_servers": [{ "name": "s1", "transport": "STDIO", "execution_path": "" }]
			}`,
			wantErr: "execution_path cannot be empty",
		},
		{
			name: "invalid SSE URL",
			content: `{
				"mcp_servers": [{ "name": "s1", "transport": "SSE", "execution_path": "invalid-path" }]
			}`,
			wantErr: "must be a valid absolute HTTP/HTTPS URL",
		},
		{
			name: "missing Gemini API key",
			content: `{
				"llm_providers": [{ "provider": "GEMINI", "api_key": "", "is_active": true }]
			}`,
			wantErr: "requires a non-empty api_key",
		},
		{
			name: "multiple active LLM providers",
			content: `{
				"llm_providers": [
					{ "provider": "GEMINI", "api_key": "k1", "is_active": true },
					{ "provider": "OPENAI", "api_key": "k2", "is_active": true }
				]
			}`,
			wantErr: "multiple active LLM providers are not allowed",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			tmpDir := t.TempDir()

			filePath := filepath.Join(tmpDir, "config.json")
			if err := os.WriteFile(filePath, []byte(tt.content), 0644); err != nil {
				t.Fatalf("failed to write test config file: %v", err)
			}

			loader := config.NewFileConfigLoader(filePath)
			_, _, err := loader.LoadConfig(context.Background())
			if err == nil {
				t.Fatal("expected validation error, got nil")
			}

			if !strings.Contains(err.Error(), tt.wantErr) {
				t.Errorf("expected error message containing %q, got %q", tt.wantErr, err.Error())
			}
		})
	}
}

func TestFileConfigLoader_SaveConfig(t *testing.T) {
	tmpDir := t.TempDir()
	filePath := filepath.Join(tmpDir, "config.json")
	loader := config.NewFileConfigLoader(filePath)
	ctx := context.Background()

	servers := []*domain.MCPServer{
		{
			Name:          "custom-server",
			Transport:     domain.TransportStdio,
			ExecutionPath: "python3",
			Args:          []string{"-m", "custom_server"},
			IsActive:      true,
		},
		{
			Name:          "remote-mcp",
			Transport:     domain.TransportSSE,
			ExecutionPath: "http://localhost:8080/sse",
			Args:          []string{},
			IsActive:      false,
		},
	}

	providers := []*domain.LLMProviderConfig{
		{
			ID:       "gemini-id",
			Provider: domain.ProviderGemini,
			APIKey:   "secret-gemini-key",
			BaseURL:  "",
			IsActive: true,
		},
	}

	// 1. Save config to disk
	if err := loader.SaveConfig(ctx, servers, providers); err != nil {
		t.Fatalf("expected no error saving config, got: %v", err)
	}

	// 2. Load config and verify round-trip
	loadedServers, loadedProviders, err := loader.LoadConfig(ctx)
	if err != nil {
		t.Fatalf("expected no error loading saved config, got: %v", err)
	}

	if len(loadedServers) != 2 {
		t.Fatalf("expected 2 servers, got %d", len(loadedServers))
	}
	if loadedServers[0].Name != "custom-server" || loadedServers[0].ExecutionPath != "python3" || !loadedServers[0].IsActive {
		t.Errorf("unexpected loaded server 0: %+v", loadedServers[0])
	}
	if loadedServers[1].Name != "remote-mcp" || loadedServers[1].ExecutionPath != "http://localhost:8080/sse" || loadedServers[1].IsActive {
		t.Errorf("unexpected loaded server 1: %+v", loadedServers[1])
	}

	if len(loadedProviders) != 1 {
		t.Fatalf("expected 1 provider, got %d", len(loadedProviders))
	}
	if loadedProviders[0].Provider != domain.ProviderGemini || loadedProviders[0].APIKey != "YOUR_GEMINI_API_KEY_HERE" || !loadedProviders[0].IsActive {
		t.Errorf("unexpected loaded provider: %+v", loadedProviders[0])
	}

	// 3. API keys must never be written to the plaintext config file
	raw, err := os.ReadFile(filePath)
	if err != nil {
		t.Fatalf("failed to read saved config: %v", err)
	}
	if strings.Contains(string(raw), "secret-gemini-key") {
		t.Errorf("config.json must not contain the plaintext API key, got:\n%s", raw)
	}
}

func TestFileConfigLoader_SaveConfig_ProvidersWithoutKeys(t *testing.T) {
	filePath := filepath.Join(t.TempDir(), "config.json")
	loader := config.NewFileConfigLoader(filePath)
	ctx := context.Background()

	// Mirrors the providers seeded by the SQLite migration: key-requiring providers with empty keys.
	providers := []*domain.LLMProviderConfig{
		{ID: "1", Provider: domain.ProviderGemini, IsActive: true},
		{ID: "2", Provider: domain.ProviderOpenAI},
		{ID: "3", Provider: domain.ProviderAnthropic},
		{ID: "4", Provider: domain.ProviderOllama, BaseURL: "http://localhost:11434"},
		{ID: "5", Provider: domain.ProviderCustom, APIKey: "custom-secret"},
	}

	if err := loader.SaveConfig(ctx, nil, providers); err != nil {
		t.Fatalf("expected seeded providers without keys to be saved, got: %v", err)
	}

	_, loaded, err := loader.LoadConfig(ctx)
	if err != nil {
		t.Fatalf("expected saved config to reload, got: %v", err)
	}

	want := map[domain.LLMProvider]string{
		domain.ProviderGemini:    "YOUR_GEMINI_API_KEY_HERE",
		domain.ProviderOpenAI:    "YOUR_OPENAI_API_KEY_HERE",
		domain.ProviderAnthropic: "YOUR_ANTHROPIC_API_KEY_HERE",
		domain.ProviderOllama:    "",
		domain.ProviderCustom:    "",
	}
	for _, p := range loaded {
		if p.APIKey != want[p.Provider] {
			t.Errorf("provider %s: expected api_key %q, got %q", p.Provider, want[p.Provider], p.APIKey)
		}
	}
}
