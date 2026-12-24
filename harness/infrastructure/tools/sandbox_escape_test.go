// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package tools_test

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"runtime"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/infrastructure/tools"
)

// newSandbox returns a sandbox directory and a sibling "outside" directory it must never reach.
func newSandbox(t *testing.T) (sandbox, outside string, settings *domain.SecuritySettings) {
	t.Helper()
	if runtime.GOOS == "windows" {
		t.Skip("symlink creation requires elevated privileges on Windows")
	}
	base := t.TempDir()
	sandbox = filepath.Join(base, "sandbox")
	outside = filepath.Join(base, "outside")
	for _, dir := range []string{sandbox, outside} {
		if err := os.Mkdir(dir, 0750); err != nil {
			t.Fatalf("mkdir %s: %v", dir, err)
		}
	}
	settings = &domain.SecuritySettings{
		SandboxMode:    domain.SandboxModeSandboxed,
		SandboxPath:    sandbox,
		AllowFileTools: true,
	}
	return sandbox, outside, settings
}

func symlink(t *testing.T, target, link string) {
	t.Helper()
	if err := os.Symlink(target, link); err != nil {
		t.Fatalf("symlink %s -> %s: %v", link, target, err)
	}
}

func assertNotExist(t *testing.T, path string) {
	t.Helper()
	if _, err := os.Lstat(path); !errors.Is(err, os.ErrNotExist) {
		t.Errorf("sandbox escape: %s was created outside the sandbox", path)
	}
}

func TestSandbox_WriteThroughDanglingSymlinkIsBlocked(t *testing.T) {
	sandbox, outside, settings := newSandbox(t)
	target := filepath.Join(outside, "pwned.txt")
	symlink(t, target, filepath.Join(sandbox, "link.txt")) // target does not exist yet

	err := tools.NewStandardExecutor().WriteFile(context.Background(), "link.txt", "evil", settings)

	if !errors.Is(err, domain.ErrSandboxViolation) {
		t.Errorf("expected ErrSandboxViolation, got %v", err)
	}
	assertNotExist(t, target)
}

func TestSandbox_WriteBelowSymlinkedDirWithMissingParentIsBlocked(t *testing.T) {
	sandbox, outside, settings := newSandbox(t)
	symlink(t, outside, filepath.Join(sandbox, "linkdir"))

	err := tools.NewStandardExecutor().WriteFile(context.Background(), "linkdir/newdir/x.txt", "evil", settings)

	if !errors.Is(err, domain.ErrSandboxViolation) {
		t.Errorf("expected ErrSandboxViolation, got %v", err)
	}
	assertNotExist(t, filepath.Join(outside, "newdir"))
}

func TestSandbox_ReadAndListThroughSymlinkOutsideAreBlocked(t *testing.T) {
	sandbox, outside, settings := newSandbox(t)
	if err := os.WriteFile(filepath.Join(outside, "secret.txt"), []byte("secret"), 0600); err != nil {
		t.Fatal(err)
	}
	symlink(t, filepath.Join(outside, "secret.txt"), filepath.Join(sandbox, "secret-link"))
	symlink(t, outside, filepath.Join(sandbox, "outside-link"))
	executor := tools.NewStandardExecutor()
	ctx := context.Background()

	if content, err := executor.ReadFile(ctx, "secret-link", settings); !errors.Is(err, domain.ErrSandboxViolation) {
		t.Errorf("ReadFile via symlink: expected ErrSandboxViolation, got content=%q err=%v", content, err)
	}
	if content, err := executor.ReadFile(ctx, "outside-link/secret.txt", settings); !errors.Is(err, domain.ErrSandboxViolation) {
		t.Errorf("ReadFile via symlinked dir: expected ErrSandboxViolation, got content=%q err=%v", content, err)
	}
	if entries, err := executor.ListDirectory(ctx, "outside-link", settings); !errors.Is(err, domain.ErrSandboxViolation) {
		t.Errorf("ListDirectory via symlinked dir: expected ErrSandboxViolation, got entries=%v err=%v", entries, err)
	}
}

func TestSandbox_SymlinksInsideSandboxStillWork(t *testing.T) {
	sandbox, _, settings := newSandbox(t)
	if err := os.MkdirAll(filepath.Join(sandbox, "real"), 0750); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(sandbox, "real", "a.txt"), []byte("hello"), 0600); err != nil {
		t.Fatal(err)
	}
	symlink(t, filepath.Join(sandbox, "real"), filepath.Join(sandbox, "alias")) // absolute target
	symlink(t, "real", filepath.Join(sandbox, "rel-alias"))                     // relative target
	executor := tools.NewStandardExecutor()
	ctx := context.Background()

	for _, p := range []string{"alias/a.txt", "rel-alias/a.txt"} {
		if content, err := executor.ReadFile(ctx, p, settings); err != nil || content != "hello" {
			t.Errorf("expected read through in-sandbox symlink %s, got content=%q err=%v", p, content, err)
		}
	}
	if entries, err := executor.ListDirectory(ctx, "rel-alias", settings); err != nil || len(entries) != 1 {
		t.Errorf("expected listing through in-sandbox symlink, got entries=%v err=%v", entries, err)
	}
	if err := executor.WriteFile(ctx, "alias/b.txt", "world", settings); err != nil {
		t.Errorf("expected write through in-sandbox symlink, got %v", err)
	}
	if data, _ := os.ReadFile(filepath.Join(sandbox, "real", "b.txt")); string(data) != "world" {
		t.Errorf("expected b.txt in the real directory, got %q", data)
	}
}

func TestSandbox_PathEdgeCases(t *testing.T) {
	sandbox, _, settings := newSandbox(t)
	executor := tools.NewStandardExecutor()
	ctx := context.Background()

	// A name that merely starts with ".." is inside the sandbox.
	if err := executor.WriteFile(ctx, "..notes.txt", "ok", settings); err != nil {
		t.Errorf("expected '..notes.txt' to be allowed, got %v", err)
	}
	// Absolute paths inside the sandbox are allowed.
	if err := executor.WriteFile(ctx, filepath.Join(sandbox, "abs.txt"), "ok", settings); err != nil {
		t.Errorf("expected absolute path inside sandbox to be allowed, got %v", err)
	}
	// Traversal that lands back inside is allowed; traversal that leaves is not.
	if err := executor.WriteFile(ctx, "sub/../inside.txt", "ok", settings); err != nil {
		t.Errorf("expected 'sub/../inside.txt' to be allowed, got %v", err)
	}
	if err := executor.WriteFile(ctx, "sub/../../escape.txt", "evil", settings); !errors.Is(err, domain.ErrSandboxViolation) {
		t.Errorf("expected ErrSandboxViolation for traversal escape, got %v", err)
	}
}

func TestSandbox_RunCommandCwdThroughSymlinkIsBlocked(t *testing.T) {
	sandbox, outside, settings := newSandbox(t)
	symlink(t, outside, filepath.Join(sandbox, "outside-link"))

	_, err := tools.NewStandardExecutor().RunCommand(context.Background(), "pwd", "outside-link", settings)

	if !errors.Is(err, domain.ErrSandboxViolation) {
		t.Errorf("expected ErrSandboxViolation for cwd via symlink, got %v", err)
	}
}
