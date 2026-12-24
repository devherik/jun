// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase

import (
	"context"
	"errors"
	"log/slog"
	"maps"
	"strings"

	"github.com/devherik/jun/harness/core/domain"
)

type SynchronizeConfigurationUseCase struct {
	configLoader ConfigurationLoader
	serverRepo   MCPServerRepository
	providerRepo LLMProviderRepository
	serverMgr    MCPServerManager
}

func NewSynchronizeConfigurationUseCase(
	configLoader ConfigurationLoader,
	serverRepo MCPServerRepository,
	providerRepo LLMProviderRepository,
	serverMgr MCPServerManager,
) *SynchronizeConfigurationUseCase {
	return &SynchronizeConfigurationUseCase{
		configLoader: configLoader,
		serverRepo:   serverRepo,
		providerRepo: providerRepo,
		serverMgr:    serverMgr,
	}
}

func (uc *SynchronizeConfigurationUseCase) Execute(ctx context.Context) error {
	// 1. Load config from loader
	servers, providers, err := uc.configLoader.LoadConfig(ctx)
	if err != nil {
		return err
	}

	// 2. Load existing servers from repository to identify decommissioned ones
	existingServers, err := uc.serverRepo.ListServers(ctx)
	if err != nil {
		return err
	}

	loadedServerNames := make(map[string]bool)
	for _, s := range servers {
		loadedServerNames[s.Name] = true
	}
	existingByName := make(map[string]*domain.MCPServer, len(existingServers))
	for _, s := range existingServers {
		existingByName[s.Name] = s
	}

	// 3. Gracefully stop and remove servers that are no longer in configuration
	for _, oldS := range existingServers {
		if !loadedServerNames[oldS.Name] {
			if err := uc.serverMgr.StopServer(ctx, oldS.Name); err != nil {
				return err
			}
			if err := uc.serverRepo.DeleteServer(ctx, oldS.Name); err != nil {
				return err
			}
		}
	}

	// 4. Update configurations and toggle active process pools. config.json carries no trust status,
	// so trust comes from the stored record (see domain.ReconcileTrust).
	for _, s := range servers {
		if existing := existingByName[s.Name]; existing != nil {
			s.Env = mergePlaceholderMap(s.Env, existing.Env)
			s.Headers = mergePlaceholderMap(s.Headers, existing.Headers)
		} else {
			s.Env = stripPlaceholders(s.Env)
			s.Headers = stripPlaceholders(s.Headers)
		}
		s.TrustStatus = domain.ReconcileTrust(existingByName[s.Name], s)
		if err := uc.serverRepo.SaveServer(ctx, s); err != nil {
			return err
		}

		if s.IsActive && s.TrustStatus != domain.TrustBlocked {
			// One server that cannot start (awaiting approval, missing binary, crashing on launch)
			// must not take the daemon down: main() exits on any error returned here. Its
			// configuration is kept and it can be started later; persistence errors stay fatal.
			if err := uc.serverMgr.StartServer(ctx, s); err != nil {
				if errors.Is(err, domain.ErrMcpServerUntrusted) {
					slog.Warn("MCP server not started: awaiting user approval", "server", s.Name, "err", err)
				} else {
					slog.Error("MCP server failed to start", "server", s.Name, "err", err)
				}
				continue
			}
		} else {
			if err := uc.serverMgr.StopServer(ctx, s.Name); err != nil {
				return err
			}
		}
	}

	// 5. Update/Save LLM configurations (BYOK) - preserving existing database API keys and IDs
	existingProviders, err := uc.providerRepo.ListProviders(ctx)
	if err == nil && len(existingProviders) > 0 {
		existingMap := make(map[domain.LLMProvider]*domain.LLMProviderConfig)
		for _, ep := range existingProviders {
			existingMap[ep.Provider] = ep
		}
		for _, p := range providers {
			p.APIKey = strings.TrimSpace(p.APIKey) // real keys never carry surrounding whitespace
			if existing, found := existingMap[p.Provider]; found {
				p.ID = existing.ID
				// Placeholders mean "keep the stored key"; never persist the placeholder text itself.
				if isPlaceholder(p.APIKey) {
					p.APIKey = existing.APIKey
				}
				if p.BaseURL == "" && existing.BaseURL != "" {
					p.BaseURL = existing.BaseURL
				}
				p.IsActive = existing.IsActive
			}
			if !isPlaceholder(p.APIKey) || existingMap[p.Provider] != nil {
				if err := uc.providerRepo.SaveProvider(ctx, p); err != nil {
					return err
				}
			}
		}
	} else {
		for _, p := range providers {
			p.APIKey = strings.TrimSpace(p.APIKey)
			if isPlaceholder(p.APIKey) {
				p.APIKey = ""
			}
			if err := uc.providerRepo.SaveProvider(ctx, p); err != nil {
				return err
			}
		}
	}

	return nil
}

// isPlaceholder reports whether key is empty or a template value such as YOUR_GEMINI_API_KEY_HERE.
// Surrounding whitespace is ignored: a key pasted with a leading space used to be mistaken for a
// placeholder, so the new key was silently dropped in favor of the stored one.
func isPlaceholder(key string) bool {
	trimmed := strings.TrimSpace(key)
	return trimmed == "" || strings.HasPrefix(strings.ToUpper(trimmed), "YOUR_")
}

func mergePlaceholderMap(incoming, existing map[string]string) map[string]string {
	if len(incoming) == 0 {
		return maps.Clone(existing)
	}
	out := make(map[string]string, len(incoming))
	for k, v := range incoming {
		if isPlaceholder(v) {
			if stored, ok := existing[k]; ok {
				out[k] = stored
			}
		} else {
			out[k] = strings.TrimSpace(v)
		}
	}
	return out
}

func stripPlaceholders(m map[string]string) map[string]string {
	if len(m) == 0 {
		return nil
	}
	out := make(map[string]string, len(m))
	for k, v := range m {
		if !isPlaceholder(v) {
			out[k] = strings.TrimSpace(v)
		}
	}
	if len(out) == 0 {
		return nil
	}
	return out
}
