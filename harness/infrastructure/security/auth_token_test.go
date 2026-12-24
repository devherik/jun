// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package security_test

import (
	"os"
	"path/filepath"
	"runtime"
	"testing"

	"github.com/devherik/jun/harness/infrastructure/security"
)

func TestGenerateAuthToken(t *testing.T) {
	a, err := security.GenerateAuthToken()
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	b, _ := security.GenerateAuthToken()
	if len(a) != 64 {
		t.Errorf("expected 64 hex chars, got %d", len(a))
	}
	if a == b {
		t.Error("expected distinct tokens on each call")
	}
}

func TestWriteAuthToken(t *testing.T) {
	path := filepath.Join(t.TempDir(), ".jun_daemon_token")

	if err := security.WriteAuthToken(path, "first"); err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if err := security.WriteAuthToken(path, "second"); err != nil {
		t.Fatalf("unexpected error on overwrite: %v", err)
	}

	data, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("failed to read token file: %v", err)
	}
	if string(data) != "second" {
		t.Errorf("expected token file to be replaced, got %q", data)
	}

	if runtime.GOOS != "windows" {
		info, err := os.Stat(path)
		if err != nil {
			t.Fatalf("failed to stat token file: %v", err)
		}
		if perm := info.Mode().Perm(); perm != 0600 {
			t.Errorf("expected permissions 0600, got %o", perm)
		}
	}

	leftovers, _ := filepath.Glob(filepath.Join(filepath.Dir(path), "*.tmp"))
	if len(leftovers) != 0 {
		t.Errorf("expected no temp files left behind, got %v", leftovers)
	}
}
