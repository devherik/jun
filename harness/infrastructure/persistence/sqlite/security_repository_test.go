// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite_test

import (
	"context"
	"os"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/infrastructure/persistence/sqlite"
)

func TestSecurityRepository(t *testing.T) {
	dbFile := "test_security.db"
	defer os.Remove(dbFile)

	dbManager, err := sqlite.NewDBManager(dbFile)
	if err != nil {
		t.Fatalf("failed to create db manager: %v", err)
	}
	defer dbManager.Close()

	repo := sqlite.NewSecurityRepository(dbManager.SQLDB())
	ctx := context.Background()

	// 1. Get default settings
	settings, err := repo.GetSecuritySettings(ctx)
	if err != nil {
		t.Fatalf("failed to get default security settings: %v", err)
	}
	if settings.SandboxMode != domain.SandboxModeSandboxed {
		t.Errorf("expected default mode SANDBOXED, got %s", settings.SandboxMode)
	}
	if !settings.RequireTerminalHITL {
		t.Errorf("expected RequireTerminalHITL to be true by default")
	}

	// 2. Update settings
	settings.SandboxMode = domain.SandboxModeFree
	settings.SandboxPath = "/custom/sandbox"
	settings.AllowFileTools = false
	settings.AllowTerminalTool = true
	settings.RequireTerminalHITL = false

	if err := repo.SaveSecuritySettings(ctx, settings); err != nil {
		t.Fatalf("failed to save security settings: %v", err)
	}

	updated, err := repo.GetSecuritySettings(ctx)
	if err != nil {
		t.Fatalf("failed to get updated settings: %v", err)
	}
	if updated.SandboxMode != domain.SandboxModeFree {
		t.Errorf("expected mode FREE, got %s", updated.SandboxMode)
	}
	if updated.SandboxPath != "/custom/sandbox" {
		t.Errorf("expected path /custom/sandbox, got %s", updated.SandboxPath)
	}
	if updated.AllowFileTools != false {
		t.Errorf("expected AllowFileTools false")
	}
	if updated.RequireTerminalHITL != false {
		t.Errorf("expected RequireTerminalHITL false")
	}

	// 3. Safe Commands
	// isAllowlisted checks persisted patterns through the domain policy (the repository only stores them)
	isAllowlisted := func(command string) bool {
		t.Helper()
		patterns, err := repo.ListSafeCommands(ctx)
		if err != nil {
			t.Fatalf("failed to list safe commands: %v", err)
		}
		return domain.IsCommandAllowlisted(command, patterns)
	}

	if isAllowlisted("git status") {
		t.Errorf("expected 'git status' to be unsafe initially")
	}

	cmd, err := repo.AddSafeCommand(ctx, "git status")
	if err != nil {
		t.Fatalf("failed to add safe command: %v", err)
	}
	if cmd.Pattern != "git status" {
		t.Errorf("expected pattern 'git status', got %s", cmd.Pattern)
	}

	// Re-add duplicate pattern should return existing
	dup, err := repo.AddSafeCommand(ctx, "git status")
	if err != nil {
		t.Fatalf("failed to re-add safe command: %v", err)
	}
	if dup.ID != cmd.ID {
		t.Errorf("expected same ID for duplicate pattern, got %s != %s", dup.ID, cmd.ID)
	}

	// Exact match
	if !isAllowlisted("git status") {
		t.Errorf("expected 'git status' to be safe")
	}

	// Prefix match with arguments
	if !isAllowlisted("git status --short") {
		t.Errorf("expected 'git status --short' to be safe")
	}

	// Non-matching
	if isAllowlisted("git commit -m 'test'") {
		t.Errorf("expected 'git commit' to NOT be safe")
	}

	// Chaining after an allowlisted prefix must never be safe
	if isAllowlisted("git status; rm -rf ~") {
		t.Errorf("expected chained command to NOT be safe")
	}

	// List
	commands, err := repo.ListSafeCommands(ctx)
	if err != nil {
		t.Fatalf("failed to list safe commands: %v", err)
	}
	if len(commands) != 1 {
		t.Errorf("expected 1 safe command, got %d", len(commands))
	}

	// Delete
	if err := repo.DeleteSafeCommand(ctx, cmd.ID); err != nil {
		t.Fatalf("failed to delete safe command: %v", err)
	}

	commandsAfter, err := repo.ListSafeCommands(ctx)
	if err != nil {
		t.Fatalf("failed to list safe commands after delete: %v", err)
	}
	if len(commandsAfter) != 0 {
		t.Errorf("expected 0 safe commands after delete, got %d", len(commandsAfter))
	}
}
