// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

//go:build !linux && !windows && !darwin

package mcp

import (
	"os/exec"
)

// PrepareCmdSysProcAttr is a fallback no-op on unsupported operating systems.
func PrepareCmdSysProcAttr(cmd *exec.Cmd) {}

// RegisterProcessLifecycle is a fallback no-op on unsupported operating systems.
func RegisterProcessLifecycle(cmd *exec.Cmd) error {
	return nil
}

// KillProcessGroup terminates the process on unsupported operating systems.
func KillProcessGroup(cmd *exec.Cmd) error {
	if cmd == nil || cmd.Process == nil {
		return nil
	}
	return cmd.Process.Kill()
}
