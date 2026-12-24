// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package config

import (
	"context"
	"crypto/rand"
	"encoding/json"
	"errors"
	"fmt"
	"net/url"
	"os"
	"path/filepath"
	"strings"

	"github.com/devherik/jun/harness/core/domain"
)

// ConfigDTO matches the JSON schema structure of the physical config.json file.
type ConfigDTO struct {
	MCPServers   []MCPServerDTO   `json:"mcp_servers"`
	LLMProviders []LLMProviderDTO `json:"llm_providers"`
}

// MCPServerDTO maps the MCP server configuration.
type MCPServerDTO struct {
	Name          string            `json:"name"`
	Transport     string            `json:"transport"` // "STDIO" or "SSE"
	ExecutionPath string            `json:"execution_path"`
	Args          []string          `json:"args"`
	Env           map[string]string `json:"env,omitempty"`
	Headers       map[string]string `json:"headers,omitempty"`
	IsActive      bool              `json:"is_active"`
}

// LLMProviderDTO maps the LLM provider configuration.
type LLMProviderDTO struct {
	Provider string `json:"provider"` // "GEMINI", "OPENAI", "ANTHROPIC", "OLLAMA", "CUSTOM"
	APIKey   string `json:"api_key"`
	BaseURL  string `json:"base_url"`
	IsActive bool   `json:"is_active"`
}

// FileConfigLoader implements the usecase.ConfigurationLoader interface using a physical JSON file.
type FileConfigLoader struct {
	filePath string
}

// NewFileConfigLoader creates a new FileConfigLoader.
func NewFileConfigLoader(filePath string) *FileConfigLoader {
	return &FileConfigLoader{filePath: filePath}
}

// LoadConfig reads, validates, and parses the config.json file, auto-generating a template if missing.
func (l *FileConfigLoader) LoadConfig(ctx context.Context) ([]*domain.MCPServer, []*domain.LLMProviderConfig, error) {
	// 1. Auto-generate template if config file does not exist
	if _, err := os.Stat(l.filePath); os.IsNotExist(err) {
		if err := l.writeTemplate(); err != nil {
			return nil, nil, fmt.Errorf("failed to auto-generate config template: %w", err)
		}
	}

	// 2. Read file contents
	data, err := os.ReadFile(l.filePath)
	if err != nil {
		return nil, nil, fmt.Errorf("failed to read configuration file: %w", err)
	}

	// 3. Unmarshal JSON
	var dto ConfigDTO
	if err := json.Unmarshal(data, &dto); err != nil {
		return nil, nil, fmt.Errorf("failed to parse configuration JSON: %w", err)
	}

	// 4. Validate schema and rules
	if err := dto.Validate(); err != nil {
		return nil, nil, fmt.Errorf("configuration validation failed: %w", err)
	}

	// 5. Map DTOs to Core Domain Entities
	var servers []*domain.MCPServer
	for _, s := range dto.MCPServers {
		servers = append(servers, &domain.MCPServer{
			Name:          s.Name,
			Transport:     domain.MCPTransport(strings.ToUpper(s.Transport)),
			ExecutionPath: s.ExecutionPath,
			Args:          s.Args,
			Env:           s.Env,
			Headers:       s.Headers,
			IsActive:      s.IsActive,
		})
	}

	var providers []*domain.LLMProviderConfig
	for _, p := range dto.LLMProviders {
		providers = append(providers, &domain.LLMProviderConfig{
			ID:       generateUUID(), // Assign a fresh stable ID for database indexing
			Provider: domain.LLMProvider(strings.ToUpper(p.Provider)),
			APIKey:   p.APIKey,
			BaseURL:  p.BaseURL,
			IsActive: p.IsActive,
		})
	}

	return servers, providers, nil
}

// Validate checks all schema constraints and domain invariants.
func (c *ConfigDTO) Validate() error {
	// Validate MCP Servers
	for _, s := range c.MCPServers {
		if strings.TrimSpace(s.Name) == "" {
			return errors.New("mcp server name cannot be empty")
		}

		t := strings.ToUpper(s.Transport)
		if t != string(domain.TransportStdio) && t != string(domain.TransportSSE) {
			return fmt.Errorf("mcp server %q has invalid transport type: %q (must be STDIO or SSE)", s.Name, s.Transport)
		}

		if t == string(domain.TransportStdio) {
			if strings.TrimSpace(s.ExecutionPath) == "" {
				return fmt.Errorf("mcp server %q (STDIO) execution_path cannot be empty", s.Name)
			}
		}

		if t == string(domain.TransportSSE) {
			u, err := url.Parse(s.ExecutionPath)
			if err != nil || u.Scheme == "" || u.Host == "" {
				return fmt.Errorf("mcp server %q (SSE) execution_path must be a valid absolute HTTP/HTTPS URL: %q", s.Name, s.ExecutionPath)
			}
		}
	}

	// Validate LLM Providers
	activeCount := 0
	for i, p := range c.LLMProviders {
		prov := strings.ToUpper(p.Provider)
		switch domain.LLMProvider(prov) {
		case domain.ProviderGemini, domain.ProviderOpenAI, domain.ProviderAnthropic:
			if strings.TrimSpace(p.APIKey) == "" {
				return fmt.Errorf("llm provider %d (%s) requires a non-empty api_key", i, p.Provider)
			}
		case domain.ProviderOllama, domain.ProviderCustom:
			// API Key can be empty for Ollama or Custom local models
		default:
			return fmt.Errorf("unsupported llm provider type: %q", p.Provider)
		}

		if p.IsActive {
			activeCount++
		}
	}

	if activeCount > 1 {
		return errors.New("multiple active LLM providers are not allowed; at most one can be active")
	}

	return nil
}

// SaveConfig serializes the MCP servers and LLM providers to the physical config.json file.
func (l *FileConfigLoader) SaveConfig(ctx context.Context, servers []*domain.MCPServer, providers []*domain.LLMProviderConfig) error {
	var serverDTOs []MCPServerDTO
	for _, s := range servers {
		if s == nil {
			continue
		}
		serverDTOs = append(serverDTOs, MCPServerDTO{
			Name:          s.Name,
			Transport:     string(s.Transport),
			ExecutionPath: s.ExecutionPath,
			Args:          s.Args,
			Env:           redactSecretMap(s.Env),
			Headers:       redactSecretMap(s.Headers),
			IsActive:      s.IsActive,
		})
	}

	var providerDTOs []LLMProviderDTO
	for _, p := range providers {
		if p == nil {
			continue
		}
		providerDTOs = append(providerDTOs, LLMProviderDTO{
			Provider: string(p.Provider),
			APIKey:   redactedAPIKey(p.Provider),
			BaseURL:  p.BaseURL,
			IsActive: p.IsActive,
		})
	}

	dto := ConfigDTO{
		MCPServers:   serverDTOs,
		LLMProviders: providerDTOs,
	}

	if err := dto.Validate(); err != nil {
		return fmt.Errorf("invalid configuration to save: %w", err)
	}

	data, err := json.MarshalIndent(dto, "", "  ")
	if err != nil {
		return fmt.Errorf("failed to marshal configuration: %w", err)
	}
	data = append(data, '\n')

	dir := filepath.Dir(l.filePath)
	if err := os.MkdirAll(dir, 0750); err != nil {
		return fmt.Errorf("failed to create config directory: %w", err)
	}

	// Atomic write using a temp file in the same directory
	tmpFile, err := os.CreateTemp(dir, "config-*.json.tmp")
	if err != nil {
		return fmt.Errorf("failed to create temp config file: %w", err)
	}
	tmpName := tmpFile.Name()

	if _, err := tmpFile.Write(data); err != nil {
		_ = tmpFile.Close()
		_ = os.Remove(tmpName)
		return fmt.Errorf("failed to write to temp config file: %w", err)
	}
	if err := tmpFile.Close(); err != nil {
		_ = os.Remove(tmpName)
		return fmt.Errorf("failed to close temp config file: %w", err)
	}

	if err := os.Chmod(tmpName, 0600); err != nil {
		_ = os.Remove(tmpName)
		return fmt.Errorf("failed to set config file permissions: %w", err)
	}

	if err := os.Rename(tmpName, l.filePath); err != nil {
		_ = os.Remove(tmpName)
		return fmt.Errorf("failed to atomically replace config file: %w", err)
	}

	return nil
}

// redactedAPIKey returns the value written to config.json in place of a provider's API key.
// Keys are stored encrypted in SQLite and must never be serialized to the plaintext config file.
// Providers that require a key get a placeholder so the file still passes Validate on reload,
// and SynchronizeConfiguration treats placeholders as "keep the stored key".
func redactedAPIKey(provider domain.LLMProvider) string {
	switch provider {
	case domain.ProviderGemini, domain.ProviderOpenAI, domain.ProviderAnthropic:
		return fmt.Sprintf("YOUR_%s_API_KEY_HERE", provider)
	default:
		return ""
	}
}

func redactSecretMap(m map[string]string) map[string]string {
	if len(m) == 0 {
		return nil
	}
	out := make(map[string]string, len(m))
	for k := range m {
		out[k] = "YOUR_MCP_SECRET_HERE"
	}
	return out
}

func (l *FileConfigLoader) writeTemplate() error {
	dir := filepath.Dir(l.filePath)
	if err := os.MkdirAll(dir, 0750); err != nil {
		return err
	}

	template := `{
  "mcp_servers": [
    {
      "name": "filesystem",
      "transport": "STDIO",
      "execution_path": "npx",
      "args": ["-y", "@modelcontextprotocol/server-filesystem", "/home/user/desktop"],
      "is_active": false
    }
  ],
  "llm_providers": [
    {
      "provider": "GEMINI",
      "api_key": "YOUR_GEMINI_API_KEY_HERE",
      "base_url": "",
      "is_active": true
    }
  ]
}
`
	return os.WriteFile(l.filePath, []byte(template), 0600)
}

func generateUUID() string {
	b := make([]byte, 16)
	_, _ = rand.Read(b)
	return fmt.Sprintf("%08x-%04x-%04x-%04x-%012x",
		b[0:4], b[4:6], b[6:8], b[8:10], b[10:])
}
