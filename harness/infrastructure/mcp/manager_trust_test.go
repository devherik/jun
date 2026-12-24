// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp_test

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"runtime"
	"slices"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/infrastructure/mcp"
)

func TestServerManager_UnsetTrustIsAuditedNotSkipped(t *testing.T) {
	// A non-existent path containing "sh" is flagged by the audit as a shell executable. Before,
	// an empty TrustStatus skipped the audit entirely and went straight to spawning the process.
	server := &domain.MCPServer{
		Name:          "shell-tool",
		Transport:     domain.TransportStdio,
		ExecutionPath: "sh-jun-audit-test-nonexistent",
		IsActive:      true,
	}
	manager := mcp.NewServerManager(nil)

	err := manager.StartServer(context.Background(), server)

	if !errors.Is(err, domain.ErrMcpServerUntrusted) {
		t.Fatalf("expected ErrMcpServerUntrusted from the audit, got %v", err)
	}
	running, _ := manager.GetRunningServers(context.Background())
	if slices.Contains(running, "shell-tool") {
		t.Error("an unaudited server must not be registered as running")
	}
}

func TestServerManager_BlockedAndUnknownTrustAreRefused(t *testing.T) {
	for _, trust := range []domain.MCPTrustStatus{domain.TrustBlocked, "SOMETHING_ELSE"} {
		server := &domain.MCPServer{Name: "x", Transport: domain.TransportStdio, ExecutionPath: "echo", IsActive: true, TrustStatus: trust}
		err := mcp.NewServerManager(nil).StartServer(context.Background(), server)
		if !errors.Is(err, domain.ErrMcpServerUntrusted) {
			t.Errorf("trust %q: expected ErrMcpServerUntrusted, got %v", trust, err)
		}
	}
}

func TestServerManager_ExecuteToolNeverAutoStartsInactiveServer(t *testing.T) {
	// The server name comes from the LLM's tool routing: a disabled server must stay disabled.
	repo := &mockServerRepo{server: &domain.MCPServer{
		Name:          "disabled",
		Transport:     domain.TransportStdio,
		ExecutionPath: "echo",
		IsActive:      false,
		TrustStatus:   domain.TrustTrusted,
	}}
	manager := mcp.NewServerManager(repo)
	ctx := context.Background()

	if _, err := manager.ExecuteTool(ctx, "disabled", "read_file", "{}"); err == nil {
		t.Fatal("expected an error for an inactive server")
	}
	running, _ := manager.GetRunningServers(ctx)
	if slices.Contains(running, "disabled") {
		t.Error("an inactive server must not be started by ExecuteTool")
	}
}

func writeMarkerBinary(t *testing.T, dir, marker string) string {
	t.Helper()
	if runtime.GOOS == "windows" {
		binary := filepath.Join(dir, "mcp-server.bat")
		script := "@echo off\r\ntype nul > \"" + marker + "\"\r\n"
		if err := os.WriteFile(binary, []byte(script), 0o755); err != nil {
			t.Fatal(err)
		}
		return binary
	}
	binary := filepath.Join(dir, "mcp-server")
	if err := os.WriteFile(binary, []byte("#!/bin/sh\ntouch "+marker+"\n"), 0o755); err != nil {
		t.Fatal(err)
	}
	return binary
}

// A pending server whose code cannot be audited stays pending and is not started until the user
// trusts it explicitly; it used to be promoted to TRUSTED and spawned (SEC-6).
func TestServerManager_UnauditableServerIsNotAutoTrusted(t *testing.T) {
	dir := t.TempDir()
	marker := filepath.Join(dir, "spawned")
	binary := writeMarkerBinary(t, dir, marker)

	for _, server := range []*domain.MCPServer{
		{Name: "npx-server", Transport: domain.TransportStdio, ExecutionPath: "npx", Args: []string{"-y", "@scope/pkg"}, IsActive: true, TrustStatus: domain.TrustPendingAudit},
		{Name: "binary-server", Transport: domain.TransportStdio, ExecutionPath: binary, IsActive: true, TrustStatus: domain.TrustPendingAudit},
	} {
		err := mcp.NewServerManager(nil).StartServer(context.Background(), server)
		if !errors.Is(err, domain.ErrMcpServerUntrusted) {
			t.Errorf("%s: expected ErrMcpServerUntrusted, got %v", server.Name, err)
		}
		if server.TrustStatus != domain.TrustPendingAudit {
			t.Errorf("%s: trust = %q, want PENDING_AUDIT", server.Name, server.TrustStatus)
		}
	}
	if _, err := os.Stat(marker); err == nil {
		t.Error("the unaudited binary was executed")
	}
}

// A server explicitly trusted by the user still starts without an audit.
func TestServerManager_ExplicitlyTrustedUnauditableServerStarts(t *testing.T) {
	dir := t.TempDir()
	marker := filepath.Join(dir, "spawned")
	binary := writeMarkerBinary(t, dir, marker)
	server := &domain.MCPServer{Name: "binary-server", Transport: domain.TransportStdio, ExecutionPath: binary, IsActive: true, TrustStatus: domain.TrustTrusted}

	err := mcp.NewServerManager(nil).StartServer(context.Background(), server)

	if errors.Is(err, domain.ErrMcpServerUntrusted) {
		t.Fatalf("a trusted server was refused: %v", err)
	}
	if _, statErr := os.Stat(marker); statErr != nil {
		t.Error("the trusted server was not executed")
	}
}
