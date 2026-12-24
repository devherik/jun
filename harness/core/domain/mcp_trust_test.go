// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain_test

import (
	"testing"

	"github.com/devherik/jun/harness/core/domain"
)

func server(trust domain.MCPTrustStatus, path string, args ...string) *domain.MCPServer {
	return &domain.MCPServer{Name: "fs", Transport: domain.TransportStdio, ExecutionPath: path, Args: args, TrustStatus: trust}
}

func TestReconcileTrust(t *testing.T) {
	tests := []struct {
		name     string
		existing *domain.MCPServer
		incoming *domain.MCPServer
		want     domain.MCPTrustStatus
	}{
		{"new server is audited", nil, server("", "npx", "srv"), domain.TrustPendingAudit},
		{"caller cannot self-approve a new server", nil, server(domain.TrustTrusted, "npx", "srv"), domain.TrustPendingAudit},
		{"blocked stays blocked when re-saved", server(domain.TrustBlocked, "npx", "srv"), server("", "npx", "srv"), domain.TrustBlocked},
		{"blocked stays blocked even if the command changes", server(domain.TrustBlocked, "npx", "srv"), server("", "node", "other.js"), domain.TrustBlocked},
		{"caller cannot unblock through a save", server(domain.TrustBlocked, "npx", "srv"), server(domain.TrustTrusted, "npx", "srv"), domain.TrustBlocked},
		{"trusted keeps trust for the same command", server(domain.TrustTrusted, "npx", "srv"), server("", "npx", "srv"), domain.TrustTrusted},
		{"trusted loses trust when the path changes", server(domain.TrustTrusted, "npx", "srv"), server("", "evil", "srv"), domain.TrustPendingAudit},
		{"trusted loses trust when args change", server(domain.TrustTrusted, "npx", "srv"), server("", "npx", "srv", "--allow-all"), domain.TrustPendingAudit},
		{"pending stays pending", server(domain.TrustPendingAudit, "npx", "srv"), server("", "npx", "srv"), domain.TrustPendingAudit},
		{"unset stored status is treated as pending", server("", "npx", "srv"), server(domain.TrustTrusted, "npx", "srv"), domain.TrustPendingAudit},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := domain.ReconcileTrust(tt.existing, tt.incoming); got != tt.want {
				t.Errorf("ReconcileTrust() = %s, want %s", got, tt.want)
			}
		})
	}
}

func TestEffectiveTrust(t *testing.T) {
	if got := (&domain.MCPServer{}).EffectiveTrust(); got != domain.TrustPendingAudit {
		t.Errorf("unset trust must be PENDING_AUDIT, got %q", got)
	}
}
