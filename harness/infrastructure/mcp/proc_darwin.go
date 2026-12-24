// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

//go:build darwin

package mcp

import (
	"errors"
	"os/exec"
	"syscall"
)

// PrepareCmdSysProcAttr configures Darwin-specific process attributes.
// Note: macOS does not support PR_SET_PDEATHSIG in its kernel.
// We configure Setpgid to create a dedicated process group, allowing graceful and forced
// group cleanup of all descendants. Stdio EOF semantics handle orphan exits when parent dies.
func PrepareCmdSysProcAttr(cmd *exec.Cmd) {
	if cmd.SysProcAttr == nil {
		cmd.SysProcAttr = &syscall.SysProcAttr{}
	}
	cmd.SysProcAttr.Setpgid = true
}

// RegisterProcessLifecycle performs post-start lifecycle registration for the subprocess on Darwin.
func RegisterProcessLifecycle(cmd *exec.Cmd) error {
	return nil
}

// KillProcessGroup forcefully terminates the subprocess and its process group on Darwin.
func KillProcessGroup(cmd *exec.Cmd) error {
	if cmd == nil || cmd.Process == nil {
		return nil
	}
	err := syscall.Kill(-cmd.Process.Pid, syscall.SIGKILL)
	if err != nil && !errors.Is(err, syscall.ESRCH) {
		return err
	}
	return nil
}
