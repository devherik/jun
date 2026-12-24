// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"fmt"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

func stdioServer(trust domain.MCPTrustStatus, active bool, args ...string) *domain.MCPServer {
	return &domain.MCPServer{
		Name:          "filesystem",
		Transport:     domain.TransportStdio,
		ExecutionPath: "npx",
		Args:          append([]string{"-y", "@modelcontextprotocol/server-filesystem"}, args...),
		IsActive:      active,
		TrustStatus:   trust,
	}
}

func TestManageMCPServer_SaveServerNeverRaisesTrust(t *testing.T) {
	tests := []struct {
		name        string
		existing    *domain.MCPServer
		incoming    *domain.MCPServer
		wantTrust   domain.MCPTrustStatus
		wantStarted bool
	}{
		{
			// The UI's "active" toggle re-saves the server without a trust status.
			name:        "toggling a blocked server active keeps it blocked and stopped",
			existing:    stdioServer(domain.TrustBlocked, false),
			incoming:    stdioServer("", true),
			wantTrust:   domain.TrustBlocked,
			wantStarted: false,
		},
		{
			name:        "a save cannot self-approve a new server",
			existing:    nil,
			incoming:    stdioServer(domain.TrustTrusted, true),
			wantTrust:   domain.TrustPendingAudit,
			wantStarted: true, // the manager audits PENDING_AUDIT before running it
		},
		{
			name:        "editing a trusted server's command sends it back to audit",
			existing:    stdioServer(domain.TrustTrusted, true),
			incoming:    stdioServer("", true, "/"),
			wantTrust:   domain.TrustPendingAudit,
			wantStarted: true,
		},
		{
			name:        "re-saving a trusted server with the same command keeps its trust",
			existing:    stdioServer(domain.TrustTrusted, false),
			incoming:    stdioServer("", true),
			wantTrust:   domain.TrustTrusted,
			wantStarted: true,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			ctx := context.Background()
			repo := NewMockMCPServerRepository()
			if tt.existing != nil {
				repo.Servers[tt.existing.Name] = tt.existing
			}
			mgr := NewMockMCPServerManager()
			uc := usecase.NewManageMCPServerUseCase(repo, mgr, NewMockLLMProviderRepository(), NewMockConfigurationWriter())

			if err := uc.SaveServer(ctx, tt.incoming); err != nil {
				t.Fatalf("SaveServer: %v", err)
			}

			saved, _ := repo.GetServer(ctx, tt.incoming.Name)
			if saved.TrustStatus != tt.wantTrust {
				t.Errorf("saved trust = %s, want %s", saved.TrustStatus, tt.wantTrust)
			}
			_, started := mgr.StartedServers[tt.incoming.Name]
			if started != tt.wantStarted {
				t.Errorf("started = %v, want %v", started, tt.wantStarted)
			}
		})
	}
}

func TestManageMCPServer_SaveServerPropagatesRepositoryErrors(t *testing.T) {
	repo := NewMockMCPServerRepository()
	repo.ErrToReturn = errors.New("database is locked")
	uc := usecase.NewManageMCPServerUseCase(repo, NewMockMCPServerManager(), NewMockLLMProviderRepository(), NewMockConfigurationWriter())

	// Failing to read the stored trust must not fall back to treating the server as new.
	if err := uc.SaveServer(context.Background(), stdioServer("", true)); err == nil {
		t.Fatal("expected an error when the stored server cannot be read")
	}
}

func TestSynchronizeConfiguration_PreservesTrustAndSkipsBlocked(t *testing.T) {
	ctx := context.Background()
	repo := NewMockMCPServerRepository()
	repo.Servers["filesystem"] = stdioServer(domain.TrustBlocked, true)
	trusted := stdioServer(domain.TrustTrusted, true)
	trusted.Name = "trusted"
	repo.Servers["trusted"] = trusted

	// config.json carries no trust status at all.
	fromConfigBlocked := stdioServer("", true)
	fromConfigTrusted := stdioServer("", true)
	fromConfigTrusted.Name = "trusted"
	loader := &MockConfigurationLoader{MCPServers: []*domain.MCPServer{fromConfigBlocked, fromConfigTrusted}}
	mgr := NewMockMCPServerManager()

	uc := usecase.NewSynchronizeConfigurationUseCase(loader, repo, NewMockLLMProviderRepository(), mgr)
	if err := uc.Execute(ctx); err != nil {
		t.Fatalf("Execute: %v", err)
	}

	if got := repo.Servers["filesystem"].TrustStatus; got != domain.TrustBlocked {
		t.Errorf("blocked server trust = %s after sync, want BLOCKED", got)
	}
	if _, started := mgr.StartedServers["filesystem"]; started {
		t.Error("a blocked server must not be started on sync")
	}
	if got := repo.Servers["trusted"].TrustStatus; got != domain.TrustTrusted {
		t.Errorf("trusted server trust = %s after sync, want TRUSTED", got)
	}
	if _, started := mgr.StartedServers["trusted"]; !started {
		t.Error("expected the trusted server to be started")
	}
}

// untrustedFirstManager refuses one server as awaiting approval and starts the rest.
type untrustedFirstManager struct {
	*MockMCPServerManager
	refuse string
}

func (m *untrustedFirstManager) StartServer(ctx context.Context, s *domain.MCPServer) error {
	if s.Name == m.refuse {
		return fmt.Errorf("%w: requires shell access", domain.ErrMcpServerUntrusted)
	}
	return m.MockMCPServerManager.StartServer(ctx, s)
}

func TestSynchronizeConfiguration_ServerAwaitingApprovalDoesNotAbortBoot(t *testing.T) {
	ctx := context.Background()
	needsApproval := stdioServer("", true)
	needsApproval.Name = "shell-tool"
	fine := stdioServer("", true)
	fine.Name = "fine"
	loader := &MockConfigurationLoader{MCPServers: []*domain.MCPServer{needsApproval, fine}}
	mgr := &untrustedFirstManager{MockMCPServerManager: NewMockMCPServerManager(), refuse: "shell-tool"}

	uc := usecase.NewSynchronizeConfigurationUseCase(loader, NewMockMCPServerRepository(), NewMockLLMProviderRepository(), mgr)
	if err := uc.Execute(ctx); err != nil {
		t.Fatalf("a server awaiting user approval must not fail the sync, got %v", err)
	}
	if _, started := mgr.StartedServers["fine"]; !started {
		t.Error("expected the other server to still be started")
	}
}

// failingStartManager fails to start one server (e.g. its binary is missing).
type failingStartManager struct {
	*MockMCPServerManager
	fail string
}

func (m *failingStartManager) StartServer(ctx context.Context, s *domain.MCPServer) error {
	if s.Name == m.fail {
		return errors.New(`failed to start MCP client: exec: "missing-binary": executable file not found in $PATH`)
	}
	return m.MockMCPServerManager.StartServer(ctx, s)
}

func TestSynchronizeConfiguration_OneServerFailingToStartDoesNotAbortBoot(t *testing.T) {
	broken := stdioServer(domain.TrustTrusted, true)
	broken.Name = "broken"
	fine := stdioServer(domain.TrustTrusted, true)
	fine.Name = "fine"
	repo := NewMockMCPServerRepository()
	repo.Servers["broken"] = stdioServer(domain.TrustTrusted, true)
	repo.Servers["broken"].Name = "broken"
	repo.Servers["fine"] = stdioServer(domain.TrustTrusted, true)
	repo.Servers["fine"].Name = "fine"
	loader := &MockConfigurationLoader{MCPServers: []*domain.MCPServer{broken, fine}}
	mgr := &failingStartManager{MockMCPServerManager: NewMockMCPServerManager(), fail: "broken"}

	uc := usecase.NewSynchronizeConfigurationUseCase(loader, repo, NewMockLLMProviderRepository(), mgr)

	// main() exits the daemon on any error returned here, so one missing binary used to take the
	// whole daemon down at boot.
	if err := uc.Execute(context.Background()); err != nil {
		t.Fatalf("a server that fails to start must not fail the sync, got %v", err)
	}
	if _, started := mgr.StartedServers["fine"]; !started {
		t.Error("expected the remaining server to be started")
	}
	if _, saved := repo.Servers["broken"]; !saved {
		t.Error("the broken server's configuration must still be kept")
	}
}

func TestSynchronizeConfiguration_RepositoryFailureStillAbortsBoot(t *testing.T) {
	repo := NewMockMCPServerRepository()
	repo.ErrToReturn = errors.New("database is locked")
	loader := &MockConfigurationLoader{MCPServers: []*domain.MCPServer{stdioServer("", true)}}

	uc := usecase.NewSynchronizeConfigurationUseCase(loader, repo, NewMockLLMProviderRepository(), NewMockMCPServerManager())
	if err := uc.Execute(context.Background()); err == nil {
		t.Fatal("a persistence failure must still be reported")
	}
}
