// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase

import (
	"context"
	"errors"
	"fmt"
	"net/url"
	"strings"

	"github.com/devherik/jun/harness/core/domain"
)

// ManageMCPServerUseCase coordinates CRUD operations, runtime process lifecycles, and configuration synchronization for MCP servers.
type ManageMCPServerUseCase struct {
	serverRepo   MCPServerRepository
	serverMgr    MCPServerManager
	providerRepo LLMProviderRepository
	configWriter ConfigurationWriter
}

// NewManageMCPServerUseCase creates a new ManageMCPServerUseCase.
func NewManageMCPServerUseCase(
	serverRepo MCPServerRepository,
	serverMgr MCPServerManager,
	providerRepo LLMProviderRepository,
	configWriter ConfigurationWriter,
) *ManageMCPServerUseCase {
	return &ManageMCPServerUseCase{
		serverRepo:   serverRepo,
		serverMgr:    serverMgr,
		providerRepo: providerRepo,
		configWriter: configWriter,
	}
}

// ValidateServer checks constraints on server configuration.
func (uc *ManageMCPServerUseCase) ValidateServer(server *domain.MCPServer) error {
	if server == nil {
		return errors.New("server cannot be nil")
	}
	if strings.TrimSpace(server.Name) == "" {
		return errors.New("server name cannot be empty")
	}

	t := strings.ToUpper(string(server.Transport))
	if t != string(domain.TransportStdio) && t != string(domain.TransportSSE) {
		return fmt.Errorf("invalid transport %q: must be STDIO or SSE", server.Transport)
	}

	if t == string(domain.TransportStdio) {
		if strings.TrimSpace(server.ExecutionPath) == "" {
			return errors.New("execution_path cannot be empty for STDIO transport")
		}
	}

	if t == string(domain.TransportSSE) {
		u, err := url.Parse(server.ExecutionPath)
		if err != nil || u.Scheme == "" || u.Host == "" {
			return fmt.Errorf("execution_path must be a valid absolute HTTP/HTTPS URL for SSE transport: %q", server.ExecutionPath)
		}
	}

	for k, v := range server.Env {
		if domain.IsBlockedEnvKey(k) || strings.ContainsRune(v, 0) {
			return fmt.Errorf("%w: disallowed environment variable %q", ErrInvalidWorkflowRequest, k)
		}
	}
	for k, v := range server.Headers {
		if domain.IsBlockedHeaderKey(k) || strings.ContainsAny(v, "\r\n\x00") {
			return fmt.Errorf("%w: disallowed HTTP header %q", ErrInvalidWorkflowRequest, k)
		}
	}

	return nil
}

// SaveServer validates, persists to database, manages process lifecycle, and syncs to config.json.
func (uc *ManageMCPServerUseCase) SaveServer(ctx context.Context, server *domain.MCPServer) error {
	if err := uc.ValidateServer(server); err != nil {
		return err
	}

	// Saving never raises trust: a blocked server stays blocked and a trusted one keeps its trust
	// only while it runs the same command (see domain.ReconcileTrust).
	existing, err := uc.serverRepo.GetServer(ctx, server.Name)
	if err != nil && !errors.Is(err, domain.ErrMcpServerNotFound) {
		return fmt.Errorf("failed to load existing server: %w", err)
	}

	var existingEnv, existingHeaders map[string]string
	if existing != nil {
		existingEnv = existing.Env
		existingHeaders = existing.Headers
	}
	reconciledEnv, err := reconcileMaskedMap(server.Env, existingEnv)
	if err != nil {
		return err
	}
	reconciledHeaders, err := reconcileMaskedMap(server.Headers, existingHeaders)
	if err != nil {
		return err
	}
	server.Env = reconciledEnv
	server.Headers = reconciledHeaders

	server.TrustStatus = domain.ReconcileTrust(existing, server)

	if err := uc.serverRepo.SaveServer(ctx, server); err != nil {
		return fmt.Errorf("failed to save server to repository: %w", err)
	}

	// Reconcile process lifecycle
	if server.IsActive && server.TrustStatus != domain.TrustBlocked {
		// Stop any existing instance to ensure fresh args/environment
		_ = uc.serverMgr.StopServer(ctx, server.Name)
		if err := uc.serverMgr.StartServer(ctx, server); err != nil {
			return fmt.Errorf("failed to start server process: %w", err)
		}
	} else {
		if err := uc.serverMgr.StopServer(ctx, server.Name); err != nil {
			return fmt.Errorf("failed to stop server process: %w", err)
		}
	}

	return uc.syncConfig(ctx)
}

// DeleteServer halts running processes, removes from database, and syncs to config.json.
func (uc *ManageMCPServerUseCase) DeleteServer(ctx context.Context, name string) error {
	if strings.TrimSpace(name) == "" {
		return errors.New("server name cannot be empty")
	}

	if err := uc.serverMgr.StopServer(ctx, name); err != nil {
		return fmt.Errorf("failed to stop server process: %w", err)
	}

	if err := uc.serverRepo.DeleteServer(ctx, name); err != nil {
		return fmt.Errorf("failed to delete server from repository: %w", err)
	}

	return uc.syncConfig(ctx)
}

// TrustServer updates trust status, halts blocked servers or starts newly trusted servers if active, and syncs to config.json.
func (uc *ManageMCPServerUseCase) TrustServer(ctx context.Context, name string, trustStatus domain.MCPTrustStatus) error {
	server, err := uc.serverRepo.GetServer(ctx, name)
	if err != nil {
		return fmt.Errorf("server %q not found: %w", name, err)
	}

	server.TrustStatus = trustStatus
	if err := uc.serverRepo.SaveServer(ctx, server); err != nil {
		return fmt.Errorf("failed to update server trust status: %w", err)
	}

	if trustStatus == domain.TrustBlocked {
		if err := uc.serverMgr.StopServer(ctx, name); err != nil {
			return fmt.Errorf("failed to stop blocked server process: %w", err)
		}
	} else if trustStatus == domain.TrustTrusted && server.IsActive {
		if err := uc.serverMgr.StartServer(ctx, server); err != nil {
			return fmt.Errorf("failed to start trusted server process: %w", err)
		}
	}

	return uc.syncConfig(ctx)
}

func (uc *ManageMCPServerUseCase) syncConfig(ctx context.Context) error {
	if uc.configWriter == nil {
		return nil
	}

	servers, err := uc.serverRepo.ListServers(ctx)
	if err != nil {
		return fmt.Errorf("failed to list servers for config sync: %w", err)
	}

	var providers []*domain.LLMProviderConfig
	if uc.providerRepo != nil {
		providers, _ = uc.providerRepo.ListProviders(ctx)
	}

	if err := uc.configWriter.SaveConfig(ctx, servers, providers); err != nil {
		return fmt.Errorf("failed to write configuration: %w", err)
	}

	return nil
}

func reconcileMaskedMap(incoming, existing map[string]string) (map[string]string, error) {
	if len(incoming) == 0 {
		return nil, nil
	}
	out := make(map[string]string, len(incoming))
	for k, v := range incoming {
		if strings.Contains(v, apiKeyMaskChar) {
			stored, ok := existing[k]
			if !ok || v != MaskAPIKey(stored) {
				return nil, domain.ErrInvalidMaskedKey
			}
			out[k] = stored
		} else {
			out[k] = v
		}
	}
	return out, nil
}
