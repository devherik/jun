// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

//go:build linux

package mcp

import (
	"errors"
	"os/exec"
	"syscall"
)

// PrepareCmdSysProcAttr configures Linux-specific process attributes.
// Pdeathsig binds the subprocess lifecycle directly to the parent process thread in the Linux kernel:
// if the parent daemon dies abruptly (e.g. SIGKILL, crash, or power loss), the kernel delivers SIGKILL to the child.
// Setpgid places the child into its own process group (pgid == pid), preventing signal bleeding and allowing group termination.
func PrepareCmdSysProcAttr(cmd *exec.Cmd) {
	if cmd.SysProcAttr == nil {
		cmd.SysProcAttr = &syscall.SysProcAttr{}
	}
	cmd.SysProcAttr.Pdeathsig = syscall.SIGKILL
	cmd.SysProcAttr.Setpgid = true
}

// RegisterProcessLifecycle performs post-start lifecycle registration for the subprocess.
// On Linux, Pdeathsig is registered at fork/clone time, so no additional kernel calls are required after start.
func RegisterProcessLifecycle(cmd *exec.Cmd) error {
	return nil
}

// KillProcessGroup forcefully terminates the subprocess and all its descendant processes
// within the same process group.
func KillProcessGroup(cmd *exec.Cmd) error {
	if cmd == nil || cmd.Process == nil {
		return nil
	}
	// With Setpgid = true, the process group ID is the negative PID.
	err := syscall.Kill(-cmd.Process.Pid, syscall.SIGKILL)
	if err != nil && !errors.Is(err, syscall.ESRCH) {
		return err
	}
	return nil
}
