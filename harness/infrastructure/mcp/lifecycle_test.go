// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp_test

import (
	"os/exec"
	"testing"

	"github.com/devherik/jun-harness/infrastructure/mcp"
)

func TestPrepareCmdSysProcAttr_Configured(t *testing.T) {
	cmd := exec.Command("sleep", "1")
	mcp.PrepareCmdSysProcAttr(cmd)

	if cmd.SysProcAttr == nil {
		t.Fatal("expected cmd.SysProcAttr to be configured, got nil")
	}
}

func TestKillProcessGroup(t *testing.T) {
	cmd := exec.Command("sleep", "60")
	mcp.PrepareCmdSysProcAttr(cmd)

	if err := cmd.Start(); err != nil {
		t.Fatalf("failed to start process: %v", err)
	}

	if err := mcp.RegisterProcessLifecycle(cmd); err != nil {
		t.Fatalf("failed to register process lifecycle: %v", err)
	}

	if err := mcp.KillProcessGroup(cmd); err != nil {
		t.Fatalf("failed to kill process group: %v", err)
	}

	// Wait returns an error when the process is terminated by a signal
	err := cmd.Wait()
	if err == nil {
		t.Fatal("expected non-nil error from Wait() on killed process")
	}

	if cmd.ProcessState == nil {
		t.Fatal("expected ProcessState to be non-nil after Wait()")
	}
}
