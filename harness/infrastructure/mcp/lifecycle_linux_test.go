// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

//go:build linux

package mcp_test

import (
	"bufio"
	"fmt"
	"os"
	"os/exec"
	"strconv"
	"strings"
	"syscall"
	"testing"
	"time"

	"github.com/devherik/jun-harness/infrastructure/mcp"
)

func TestPrepareCmdSysProcAttr_Linux(t *testing.T) {
	cmd := exec.Command("sleep", "1")
	mcp.PrepareCmdSysProcAttr(cmd)

	if cmd.SysProcAttr == nil {
		t.Fatal("expected cmd.SysProcAttr to be configured, got nil")
	}

	if cmd.SysProcAttr.Pdeathsig != syscall.SIGKILL {
		t.Errorf("expected Pdeathsig to be syscall.SIGKILL (%v), got %v", syscall.SIGKILL, cmd.SysProcAttr.Pdeathsig)
	}
	if !cmd.SysProcAttr.Setpgid {
		t.Errorf("expected Setpgid to be true on Linux, got false")
	}
}

// Helper process used to simulate a parent daemon that suddenly dies (SIGKILL).
func TestHelperSubprocessParent(t *testing.T) {
	if os.Getenv("GO_WANT_HELPER_PARENT") != "1" {
		return
	}

	// We spawn a long-running child process ("sleep 60") with our lifecycle binder
	child := exec.Command("sleep", "60")
	mcp.PrepareCmdSysProcAttr(child)

	if err := child.Start(); err != nil {
		fmt.Fprintf(os.Stderr, "failed to start child: %v\n", err)
		os.Exit(1)
	}

	if err := mcp.RegisterProcessLifecycle(child); err != nil {
		fmt.Fprintf(os.Stderr, "failed to register process: %v\n", err)
		os.Exit(1)
	}

	// Print child PID for the orchestrating test runner to observe
	fmt.Printf("CHILD_PID:%d\n", child.Process.Pid)

	// Sleep forever waiting to be abruptly killed by the test runner
	select {}
}

func TestZombieMitigation_ParentSuddenDeath(t *testing.T) {
	// 1. Launch the helper dummy-parent process
	parentCmd := exec.Command(os.Args[0], "-test.run=TestHelperSubprocessParent")
	parentCmd.Env = append(os.Environ(), "GO_WANT_HELPER_PARENT=1")

	stdout, err := parentCmd.StdoutPipe()
	if err != nil {
		t.Fatalf("failed to create stdout pipe: %v", err)
	}
	defer stdout.Close()

	if err := parentCmd.Start(); err != nil {
		t.Fatalf("failed to start helper parent: %v", err)
	}

	// Read the child PID printed by the helper parent
	scanner := bufio.NewScanner(stdout)
	var childPid int
	for scanner.Scan() {
		line := scanner.Text()
		if after, ok := strings.CutPrefix(line, "CHILD_PID:"); ok {
			pidStr := after
			childPid, err = strconv.Atoi(pidStr)
			if err != nil {
				_ = parentCmd.Process.Kill()
				t.Fatalf("invalid child PID %q: %v", pidStr, err)
			}
			break
		}
	}
	if err := scanner.Err(); err != nil {
		_ = parentCmd.Process.Kill()
		t.Fatalf("error reading helper parent stdout: %v", err)
	}

	if childPid == 0 {
		_ = parentCmd.Process.Kill()
		t.Fatal("failed to read child PID from helper parent")
	}

	// Verify child process is currently alive
	if err := syscall.Kill(childPid, 0); err != nil {
		_ = parentCmd.Process.Kill()
		t.Fatalf("child process %d is not alive before parent kill: %v", childPid, err)
	}

	// 2. Abruptly KILL the parent process with SIGKILL (simulating kill -9 or ungraceful crash)
	if err := parentCmd.Process.Kill(); err != nil {
		t.Fatalf("failed to kill parent process: %v", err)
	}
	_ = parentCmd.Wait()

	// 3. Assert that the child process was killed by the kernel due to Pdeathsig
	// We poll for up to 1 second to allow kernel signal delivery and process reaper cleanup
	dead := false
	deadline := time.Now().Add(1 * time.Second)
	for time.Now().Before(deadline) {
		err := syscall.Kill(childPid, 0)
		if err != nil {
			// Process is dead (ESRCH: no such process)
			dead = true
			break
		}
		time.Sleep(20 * time.Millisecond)
	}

	if !dead {
		// Clean up leaked child if test fails
		_ = syscall.Kill(childPid, syscall.SIGKILL)
		t.Fatalf("zombie process detected! Child PID %d survived after parent was killed with SIGKILL", childPid)
	}
}
