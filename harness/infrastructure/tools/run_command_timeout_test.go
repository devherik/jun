// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package tools_test

import (
	"context"
	"errors"
	"runtime"
	"strings"
	"testing"
	"time"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/infrastructure/tools"
)

func freeSettings(t *testing.T) *domain.SecuritySettings {
	t.Helper()
	if runtime.GOOS == "windows" {
		t.Skip("exercises POSIX process groups")
	}
	return &domain.SecuritySettings{SandboxMode: domain.SandboxModeFree, SandboxPath: t.TempDir(), AllowTerminalTool: true}
}

func TestRunCommand_DeadlineKillsGrandchildrenHoldingThePipe(t *testing.T) {
	settings := freeSettings(t)
	ctx, cancel := context.WithTimeout(context.Background(), 500*time.Millisecond)
	defer cancel()

	start := time.Now()
	// The backgrounded sleep inherits stdout: killing only the shell used to leave it holding the
	// pipe, so CombinedOutput kept waiting for the grandchild long past the deadline.
	_, err := tools.NewStandardExecutor().RunCommand(ctx, "sleep 30 & sleep 30", "", settings)
	elapsed := time.Since(start)

	if err == nil {
		t.Fatal("expected an error when the deadline expires")
	}
	if elapsed > 5*time.Second {
		t.Fatalf("RunCommand took %v; the deadline was not honored", elapsed)
	}
}

func TestRunCommand_ReportsCancellationDistinctFromTimeout(t *testing.T) {
	settings := freeSettings(t)
	ctx, cancel := context.WithCancel(context.Background())
	go func() {
		time.Sleep(300 * time.Millisecond)
		cancel() // the client disconnected
	}()

	_, err := tools.NewStandardExecutor().RunCommand(ctx, "sleep 30", "", settings)

	if !errors.Is(err, context.Canceled) {
		t.Fatalf("expected a context.Canceled error, got %v", err)
	}
	if strings.Contains(err.Error(), "timed out") {
		t.Errorf("a cancellation must not be reported as a timeout: %v", err)
	}
}

func TestRunCommand_BackgroundedProcessDoesNotBlockCompletion(t *testing.T) {
	settings := freeSettings(t)

	start := time.Now()
	out, err := tools.NewStandardExecutor().RunCommand(context.Background(), "sleep 30 & echo started", "", settings)
	elapsed := time.Since(start)

	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if !strings.Contains(out, "started") {
		t.Errorf("expected the command output, got %q", out)
	}
	if elapsed > 10*time.Second {
		t.Fatalf("RunCommand took %v: a backgrounded grandchild kept it waiting", elapsed)
	}
}
