// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package tools_test

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/infrastructure/tools"
)

func TestStandardExecutor_FilesystemOperations(t *testing.T) {
	tempDir, err := os.MkdirTemp("", "jun_sandbox_test_*")
	if err != nil {
		t.Fatalf("failed to create temp dir: %v", err)
	}
	defer os.RemoveAll(tempDir)

	executor := tools.NewStandardExecutor()
	ctx := context.Background()

	sandboxSettings := &domain.SecuritySettings{
		SandboxMode:       domain.SandboxModeSandboxed,
		SandboxPath:       tempDir,
		AllowFileTools:    true,
		AllowTerminalTool: true,
	}

	// 1. Write file within sandbox
	filePath := "notes/todo.txt"
	fileContent := "Buy groceries\nWrite code\n"
	err = executor.WriteFile(ctx, filePath, fileContent, sandboxSettings)
	if err != nil {
		t.Fatalf("WriteFile failed: %v", err)
	}

	// 2. Read file within sandbox
	readBack, err := executor.ReadFile(ctx, filePath, sandboxSettings)
	if err != nil {
		t.Fatalf("ReadFile failed: %v", err)
	}
	if readBack != fileContent {
		t.Errorf("expected content %q, got %q", fileContent, readBack)
	}

	// 3. List directory
	entries, err := executor.ListDirectory(ctx, "notes", sandboxSettings)
	if err != nil {
		t.Fatalf("ListDirectory failed: %v", err)
	}
	if len(entries) != 1 || entries[0].Name != "todo.txt" || entries[0].IsDir {
		t.Errorf("unexpected directory entries: %+v", entries)
	}

	// 4. Boundary violation attempt: ../ outside sandbox
	escapeAttempt := "../escape.txt"
	err = executor.WriteFile(ctx, escapeAttempt, "evil", sandboxSettings)
	if !errors.Is(err, domain.ErrSandboxViolation) {
		t.Errorf("expected ErrSandboxViolation for relative escape, got %v", err)
	}

	outsidePath := filepath.Join(filepath.Dir(tempDir), "jun_outside_escape_target.txt")
	_, err = executor.ReadFile(ctx, outsidePath, sandboxSettings)
	if !errors.Is(err, domain.ErrSandboxViolation) {
		t.Errorf("expected ErrSandboxViolation for absolute escape, got %v", err)
	}

	// 5. Free mode allows accessing temp directory from relative or absolute
	freeSettings := &domain.SecuritySettings{
		SandboxMode:       domain.SandboxModeFree,
		SandboxPath:       tempDir,
		AllowFileTools:    true,
		AllowTerminalTool: true,
	}
	outsideFile := filepath.Join(os.TempDir(), "jun_free_test.txt")
	defer os.Remove(outsideFile)

	err = executor.WriteFile(ctx, outsideFile, "free content", freeSettings)
	if err != nil {
		t.Fatalf("WriteFile in free mode failed: %v", err)
	}
	freeRead, err := executor.ReadFile(ctx, outsideFile, freeSettings)
	if err != nil {
		t.Fatalf("ReadFile in free mode failed: %v", err)
	}
	if freeRead != "free content" {
		t.Errorf("expected 'free content', got %q", freeRead)
	}
}

func TestStandardExecutor_RunCommand(t *testing.T) {
	tempDir, err := os.MkdirTemp("", "jun_sandbox_cmd_test_*")
	if err != nil {
		t.Fatalf("failed to create temp dir: %v", err)
	}
	defer os.RemoveAll(tempDir)

	executor := tools.NewStandardExecutor()
	ctx := context.Background()

	settings := &domain.SecuritySettings{
		SandboxMode:       domain.SandboxModeSandboxed,
		SandboxPath:       tempDir,
		AllowFileTools:    true,
		AllowTerminalTool: true,
	}

	output, err := executor.RunCommand(ctx, "echo hello world", "", settings)
	if err != nil {
		t.Fatalf("RunCommand failed: %v", err)
	}
	if !strings.Contains(output, "hello world") {
		t.Errorf("expected output to contain 'hello world', got %q", output)
	}

	// Attempt running in invalid cwd outside sandbox
	outsideDir := filepath.Dir(tempDir)
	_, err = executor.RunCommand(ctx, "echo test", outsideDir, settings)
	if !errors.Is(err, domain.ErrSandboxViolation) {
		t.Errorf("expected ErrSandboxViolation for cwd %s, got %v", outsideDir, err)
	}
}
