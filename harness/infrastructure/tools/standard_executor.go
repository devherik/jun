// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package tools

import (
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"time"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/infrastructure/mcp"
)

const (
	maxReadFileBytes  = 5 * 1024 * 1024 // 5 MB
	defaultCmdTimeout = 60 * time.Second
	// cmdWaitDelay bounds how long RunCommand waits for output pipes after the shell exits (or is
	// killed). A backgrounded grandchild inherits them and would otherwise keep Wait blocked.
	cmdWaitDelay = 2 * time.Second
)

type StandardExecutor struct{}

func NewStandardExecutor() *StandardExecutor {
	return &StandardExecutor{}
}

// sandboxPath is a validated tool path. In sandboxed mode, file operations go through an os.Root
// opened at base using rel, so the kernel resolves every component (openat) and refuses symlinks or
// ".." that leave the sandbox — including links swapped in after validation.
type sandboxPath struct {
	abs       string // absolute path (symlinks in the sandbox base resolved)
	base      string // resolved sandbox directory; empty when the sandbox is not enforced
	rel       string // path relative to base
	sandboxed bool
}

// ValidatePath resolves and enforces sandbox boundaries if sandbox mode is active.
func (e *StandardExecutor) ValidatePath(targetPath string, settings *domain.SecuritySettings) (string, error) {
	p, err := e.resolvePath(targetPath, settings)
	if err != nil {
		return "", err
	}
	return p.abs, nil
}

func (e *StandardExecutor) resolvePath(targetPath string, settings *domain.SecuritySettings) (sandboxPath, error) {
	if settings == nil {
		settings = domain.DefaultSecuritySettings()
	}

	trimmed := strings.TrimSpace(targetPath)
	if trimmed == "" {
		trimmed = "."
	}

	baseDir := "."
	if settings.SandboxPath != "" {
		baseDir = settings.SandboxPath
	}

	rawBase, err := filepath.Abs(baseDir)
	if err != nil {
		return sandboxPath{}, fmt.Errorf("failed to resolve sandbox base path: %w", err)
	}

	if settings.SandboxMode != domain.SandboxModeSandboxed {
		absTarget := trimmed
		if !filepath.IsAbs(absTarget) {
			absTarget = filepath.Join(rawBase, absTarget)
		}
		return sandboxPath{abs: filepath.Clean(absTarget)}, nil
	}

	base, err := filepath.EvalSymlinks(rawBase)
	if err != nil {
		return sandboxPath{}, fmt.Errorf("sandbox directory is unavailable: %w", err)
	}

	// Lexical containment: accept absolute paths spelled with either the configured or the resolved base.
	var rel string
	if filepath.IsAbs(trimmed) {
		rel, err = relInside(base, trimmed)
		if err != nil {
			rel, err = relInside(rawBase, trimmed)
		}
	} else {
		rel, err = relInside(base, filepath.Join(base, trimmed))
	}
	if err != nil {
		return sandboxPath{}, err
	}
	absTarget := filepath.Join(base, rel)

	// Symlink containment: resolve the deepest existing ancestor (the target itself when it exists).
	// A dangling symlink or an unresolvable component is treated as a violation, never skipped.
	existing := absTarget
	for {
		if _, statErr := os.Lstat(existing); statErr == nil {
			break
		}
		parent := filepath.Dir(existing)
		if parent == existing || parent == base {
			existing = base
			break
		}
		existing = parent
	}
	resolved, err := filepath.EvalSymlinks(existing)
	if err != nil {
		return sandboxPath{}, domain.ErrSandboxViolation
	}
	resolvedRel, err := relInside(base, resolved)
	if err != nil {
		return sandboxPath{}, err
	}

	// Hand os.Root the symlink-free path: it rejects absolute symlinks even when they point back
	// inside the sandbox, while any link swapped in after this check is still confined by it.
	suffix, err := filepath.Rel(existing, absTarget)
	if err != nil {
		return sandboxPath{}, domain.ErrSandboxViolation
	}
	rel = filepath.Join(resolvedRel, suffix)

	return sandboxPath{abs: filepath.Join(base, rel), base: base, rel: rel, sandboxed: true}, nil
}

// relInside returns target relative to base, or ErrSandboxViolation when target lies outside base.
func relInside(base, target string) (string, error) {
	rel, err := filepath.Rel(base, filepath.Clean(target))
	if err != nil || rel == ".." || strings.HasPrefix(rel, ".."+string(filepath.Separator)) || filepath.IsAbs(rel) {
		return "", domain.ErrSandboxViolation
	}
	return rel, nil
}

// withRoot runs fn with an os.Root confined to the sandbox, or with a nil root in free mode.
func withRoot(p sandboxPath, fn func(root *os.Root) error) error {
	if !p.sandboxed {
		return fn(nil)
	}
	root, err := os.OpenRoot(p.base)
	if err != nil {
		return fmt.Errorf("failed to open sandbox directory: %w", err)
	}
	defer root.Close()
	return fn(root)
}

func (e *StandardExecutor) ReadFile(ctx context.Context, path string, settings *domain.SecuritySettings) (string, error) {
	p, err := e.resolvePath(path, settings)
	if err != nil {
		return "", err
	}

	var result string
	err = withRoot(p, func(root *os.Root) error {
		var file *os.File
		var openErr error
		if root != nil {
			file, openErr = root.Open(p.rel)
		} else {
			file, openErr = os.Open(p.abs) // #nosec G304 -- free mode: user explicitly disabled the sandbox
		}
		if openErr != nil {
			return fmt.Errorf("failed to open file %s: %w", path, openErr)
		}
		defer file.Close()

		fi, statErr := file.Stat()
		if statErr != nil {
			return fmt.Errorf("failed to stat file %s: %w", path, statErr)
		}
		if fi.IsDir() {
			return fmt.Errorf("path %s is a directory, not a file", path)
		}

		content, readErr := io.ReadAll(io.LimitReader(file, maxReadFileBytes+1))
		if readErr != nil {
			return fmt.Errorf("failed to read file %s: %w", path, readErr)
		}
		if len(content) > maxReadFileBytes {
			result = string(content[:maxReadFileBytes]) + "\n\n[TRUNCATED: File exceeds maximum allowed read limit of 5MB]"
			return nil
		}
		result = string(content)
		return nil
	})
	return result, err
}

func (e *StandardExecutor) WriteFile(ctx context.Context, path string, content string, settings *domain.SecuritySettings) error {
	p, err := e.resolvePath(path, settings)
	if err != nil {
		return err
	}

	return withRoot(p, func(root *os.Root) error {
		if root != nil {
			if err := root.MkdirAll(filepath.Dir(p.rel), 0750); err != nil {
				return fmt.Errorf("failed to create directory structure for %s: %w", path, err)
			}
			if err := root.WriteFile(p.rel, []byte(content), 0600); err != nil {
				return fmt.Errorf("failed to write file %s: %w", path, err)
			}
			return nil
		}

		if err := os.MkdirAll(filepath.Dir(p.abs), 0750); err != nil {
			return fmt.Errorf("failed to create directory structure for %s: %w", path, err)
		}
		if err := os.WriteFile(p.abs, []byte(content), 0600); err != nil {
			return fmt.Errorf("failed to write file %s: %w", path, err)
		}
		return nil
	})
}

func (e *StandardExecutor) ListDirectory(ctx context.Context, path string, settings *domain.SecuritySettings) ([]domain.DirectoryEntry, error) {
	p, err := e.resolvePath(path, settings)
	if err != nil {
		return nil, err
	}

	var results []domain.DirectoryEntry
	err = withRoot(p, func(root *os.Root) error {
		var dir *os.File
		var openErr error
		if root != nil {
			dir, openErr = root.Open(p.rel)
		} else {
			dir, openErr = os.Open(p.abs) // #nosec G304 -- free mode: user explicitly disabled the sandbox
		}
		if openErr != nil {
			return fmt.Errorf("failed to read directory %s: %w", path, openErr)
		}
		defer dir.Close()

		entries, readErr := dir.ReadDir(-1)
		if readErr != nil {
			return fmt.Errorf("failed to read directory %s: %w", path, readErr)
		}
		for _, entry := range entries {
			var size int64
			if info, err := entry.Info(); err == nil {
				size = info.Size()
			}
			results = append(results, domain.DirectoryEntry{
				Name:  entry.Name(),
				IsDir: entry.IsDir(),
				Size:  size,
			})
		}
		return nil
	})
	return results, err
}

func (e *StandardExecutor) RunCommand(ctx context.Context, command string, cwd string, settings *domain.SecuritySettings) (string, error) {
	trimmedCmd := strings.TrimSpace(command)
	if trimmedCmd == "" {
		return "", errors.New("command cannot be empty")
	}

	// Determine working directory
	var execCwd string
	if cwd != "" {
		resolvedCwd, err := e.ValidatePath(cwd, settings)
		if err != nil {
			return "", fmt.Errorf("invalid working directory: %w", err)
		}
		execCwd = resolvedCwd
	} else {
		if settings != nil && settings.SandboxMode == domain.SandboxModeSandboxed && settings.SandboxPath != "" {
			absSandbox, err := filepath.Abs(settings.SandboxPath)
			if err == nil {
				execCwd = absSandbox
			}
		}
	}

	timeoutCtx, cancel := context.WithTimeout(ctx, defaultCmdTimeout)
	defer cancel()

	var cmd *exec.Cmd
	if runtime.GOOS == "windows" {
		// #nosec G204 -- terminal command execution is gated by HITL approval and safe command allowlist
		cmd = exec.CommandContext(timeoutCtx, "cmd.exe", "/C", trimmedCmd)
	} else {
		// #nosec G204 -- terminal command execution is gated by HITL approval and safe command allowlist
		cmd = exec.CommandContext(timeoutCtx, "/bin/sh", "-c", trimmedCmd)
	}

	if execCwd != "" {
		cmd.Dir = execCwd
	}

	// Apply kernel anti-zombie subprocess protections and process group isolation
	mcp.PrepareCmdSysProcAttr(cmd)
	// On timeout or cancellation kill the whole process group, not just the shell: a grandchild
	// holding stdout would otherwise keep CombinedOutput blocked long past the deadline.
	cmd.Cancel = func() error { return mcp.KillProcessGroup(cmd) }
	cmd.WaitDelay = cmdWaitDelay

	outputBytes, cmdErr := cmd.CombinedOutput()

	if err := timeoutCtx.Err(); err != nil {
		_ = mcp.KillProcessGroup(cmd)
		if errors.Is(err, context.Canceled) {
			return "", fmt.Errorf("command cancelled: %w", err)
		}
		return "", fmt.Errorf("command timed out: %w", err)
	}
	// The shell finished but a backgrounded process still held the pipes when WaitDelay expired:
	// the command itself succeeded, and its output up to that point was captured.
	if errors.Is(cmdErr, exec.ErrWaitDelay) {
		cmdErr = nil
	}

	output := string(outputBytes)
	if cmdErr != nil {
		return output, fmt.Errorf("command execution returned error: %w. Output: %s", cmdErr, output)
	}

	return output, nil
}
