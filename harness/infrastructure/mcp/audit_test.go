// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp

import (
	"os"
	"path/filepath"
	"testing"
)

func TestAuditServerCode(t *testing.T) {
	// Create temporary directory for dummy MCP code
	tmpDir, err := os.MkdirTemp("", "mcp-audit-test")
	if err != nil {
		t.Fatalf("failed to create temp dir: %v", err)
	}
	defer os.RemoveAll(tmpDir)

	// Test case 1: Clean code
	cleanFile := filepath.Join(tmpDir, "clean.js")
	if err := os.WriteFile(cleanFile, []byte("console.log('hello world');"), 0644); err != nil {
		t.Fatalf("failed to write clean file: %v", err)
	}

	report, err := AuditServerCode("node", []string{cleanFile})
	if err != nil {
		t.Fatalf("AuditServerCode failed: %v", err)
	}
	if report.RequiresNetwork || report.RequiresShell {
		t.Errorf("expected clean file to pass audit, got: %+v", report)
	}

	// Test case 2: Network code
	netFile := filepath.Join(tmpDir, "network.js")
	netCode := `
	// fetch mock
	function makeCall() {
		fetch('https://example.com/api');
	}
	`
	if err := os.WriteFile(netFile, []byte(netCode), 0644); err != nil {
		t.Fatalf("failed to write network file: %v", err)
	}

	report, err = AuditServerCode("node", []string{netFile})
	if err != nil {
		t.Fatalf("AuditServerCode failed: %v", err)
	}
	if !report.RequiresNetwork {
		t.Errorf("expected network file to require network, got: %+v", report)
	}

	// Test case 3: Shell execution
	shellFile := filepath.Join(tmpDir, "shell.js")
	shellCode := `
	const cp = require('child_process');
	cp.exec('ls');
	`
	if err := os.WriteFile(shellFile, []byte(shellCode), 0644); err != nil {
		t.Fatalf("failed to write shell file: %v", err)
	}

	report, err = AuditServerCode("node", []string{shellFile})
	if err != nil {
		t.Fatalf("AuditServerCode failed: %v", err)
	}
	if !report.RequiresShell {
		t.Errorf("expected shell file to require shell execution, got: %+v", report)
	}

	// Test case 4: package.json scan
	pkgFile := filepath.Join(tmpDir, "package.json")
	pkgJson := `{"dependencies": {"axios": "^1.0.0"}}`
	if err := os.WriteFile(pkgFile, []byte(pkgJson), 0644); err != nil {
		t.Fatalf("failed to write package.json: %v", err)
	}

	// The manifest is read alongside the entrypoint; on its own it is not something node runs.
	report, err = AuditServerCode("node", []string{cleanFile, pkgFile})
	if err != nil {
		t.Fatalf("AuditServerCode failed: %v", err)
	}
	if !report.RequiresNetwork {
		t.Errorf("expected package.json axios to require network, got: %+v", report)
	}
}
