// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

//go:build windows

package mcp

import (
	"fmt"
	"os/exec"
	"sync"
	"syscall"
	"unsafe"

	"golang.org/x/sys/windows"
)

var (
	globalJobOnce   sync.Once
	globalJobHandle windows.Handle
	globalJobErr    error
)

// getOrCreateJobObject retrieves or initializes the Win32 Job Object configured with
// JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE. When the parent daemon terminates (even via crash
// or taskkill /F), the Windows kernel automatically terminates all processes in the job.
func getOrCreateJobObject() (windows.Handle, error) {
	globalJobOnce.Do(func() {
		h, err := windows.CreateJobObject(nil, nil)
		if err != nil {
			globalJobErr = fmt.Errorf("failed to create Win32 Job Object: %w", err)
			return
		}

		info := windows.JOBOBJECT_EXTENDED_LIMIT_INFORMATION{
			BasicLimitInformation: windows.JOBOBJECT_BASIC_LIMIT_INFORMATION{
				LimitFlags: windows.JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE,
			},
		}

		_, err = windows.SetInformationJobObject(
			h,
			windows.JobObjectExtendedLimitInformation,
			uintptr(unsafe.Pointer(&info)),
			uint32(unsafe.Sizeof(info)),
		)
		if err != nil {
			_ = windows.CloseHandle(h)
			globalJobErr = fmt.Errorf("failed to set Job Object extended limit: %w", err)
			return
		}

		globalJobHandle = h
	})
	return globalJobHandle, globalJobErr
}

// PrepareCmdSysProcAttr configures Windows-specific process attributes.
func PrepareCmdSysProcAttr(cmd *exec.Cmd) {
	if cmd.SysProcAttr == nil {
		cmd.SysProcAttr = &syscall.SysProcAttr{
			HideWindow: true,
		}
	} else {
		cmd.SysProcAttr.HideWindow = true
	}
}

// RegisterProcessLifecycle assigns the started process to the daemon's Job Object.
// Any processes spawned by this child will also inherit this Job Object, guaranteeing
// that the entire subtree is eliminated by the Windows kernel if the daemon terminates.
func RegisterProcessLifecycle(cmd *exec.Cmd) error {
	if cmd == nil || cmd.Process == nil {
		return nil
	}
	job, err := getOrCreateJobObject()
	if err != nil {
		return err
	}

	hProcess, err := windows.OpenProcess(windows.PROCESS_SET_QUOTA|windows.PROCESS_TERMINATE, false, uint32(cmd.Process.Pid))
	if err != nil {
		return fmt.Errorf("failed to open process %d handle: %w", cmd.Process.Pid, err)
	}
	defer windows.CloseHandle(hProcess)

	err = windows.AssignProcessToJobObject(job, hProcess)
	if err != nil {
		return fmt.Errorf("failed to assign process %d to Job Object: %w", cmd.Process.Pid, err)
	}
	return nil
}

// KillProcessGroup forcefully terminates the subprocess on Windows.
func KillProcessGroup(cmd *exec.Cmd) error {
	if cmd == nil || cmd.Process == nil {
		return nil
	}
	return cmd.Process.Kill()
}
