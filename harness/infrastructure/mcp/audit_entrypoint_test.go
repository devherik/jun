// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// The audit can only vouch for code it read. Commands resolved from PATH (npx, uvx, docker),
// compiled binaries and module invocations leave nothing to inspect, so they get no entrypoint
// and must not be auto-trusted (SEC-6).
func TestAuditServerCode_EntrypointMustBeLocalSource(t *testing.T) {
	dir := t.TempDir()
	write := func(name, content string, mode os.FileMode) string {
		path := filepath.Join(dir, name)
		if err := os.WriteFile(path, []byte(content), mode); err != nil {
			t.Fatal(err)
		}
		return path
	}
	serverJS := write("server.js", "console.log('hi');", 0o644)
	serverPy := write("server.py", "print('hi')", 0o755)
	binary := write("mcp-server", "\x7fELF not really", 0o755)
	script := write("run.sh", "echo hi", 0o755)

	cases := []struct {
		name           string
		execPath       string
		args           []string
		wantEntrypoint string
		wantShell      bool
	}{
		{"npx package", "npx", []string{"-y", "@modelcontextprotocol/server-filesystem", dir}, "", false},
		{"uvx package", "uvx", []string{"mcp-server-fetch"}, "", false},
		{"docker image", "docker", []string{"run", "-i", "--rm", "mcp/fetch"}, "", false},
		{"python module", "python3", []string{"-m", "mcp_server_time"}, "", false},
		{"compiled binary", binary, nil, "", false},
		{"shell script", "/bin/bash", []string{script}, "", true},
		{"node entrypoint", "node", []string{serverJS}, serverJS, false},
		{"source file executed directly", serverPy, nil, serverPy, false},
		{"entrypoint after flags", "node", []string{"--no-warnings", serverJS, dir}, serverJS, false},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			report, err := AuditServerCode(tc.execPath, tc.args)
			if err != nil {
				t.Fatalf("AuditServerCode: %v", err)
			}
			if report.Entrypoint != tc.wantEntrypoint {
				t.Errorf("Entrypoint = %q, want %q", report.Entrypoint, tc.wantEntrypoint)
			}
			if tc.wantEntrypoint != "" && report.FilesScanned == 0 {
				t.Error("an entrypoint was found but no file was scanned")
			}
			if report.RequiresShell != tc.wantShell {
				t.Errorf("RequiresShell = %v, want %v", report.RequiresShell, tc.wantShell)
			}
		})
	}
}

// "npx" used to be checked for shells by substring ("sh" in the name); names are compared whole.
func TestAuditServerCode_ShellDetectionByName(t *testing.T) {
	for exe, want := range map[string]bool{
		"sh": true, "/usr/bin/bash": true, "zsh": true, "pwsh": true, "cmd.exe": true,
		"npx": false, "shiny-server": false, "/opt/bin/fish-mcp": false,
	} {
		report, err := AuditServerCode(exe, nil)
		if err != nil {
			t.Fatalf("%s: %v", exe, err)
		}
		if report.RequiresShell != want {
			t.Errorf("%s: RequiresShell = %v, want %v", exe, report.RequiresShell, want)
		}
	}
}

// A directory argument may be the user's data (the filesystem server's allowed root), so the
// walk is bounded instead of reading a whole home directory on every boot.
func TestAuditServerCode_DirectoryWalkIsBounded(t *testing.T) {
	dir := t.TempDir()
	entry := filepath.Join(dir, "server.js")
	if err := os.WriteFile(entry, []byte("console.log(1)"), 0o644); err != nil {
		t.Fatal(err)
	}
	data := filepath.Join(dir, "data")
	if err := os.Mkdir(data, 0o755); err != nil {
		t.Fatal(err)
	}
	for i := 0; i < maxAuditedFiles+50; i++ {
		if err := os.WriteFile(filepath.Join(data, fmt.Sprintf("f%d.js", i)), []byte("x"), 0o644); err != nil {
			t.Fatal(err)
		}
	}

	report, err := AuditServerCode("node", []string{entry, data})
	if err != nil {
		t.Fatalf("AuditServerCode: %v", err)
	}
	if report.FilesScanned > maxAuditedFiles {
		t.Errorf("scanned %d files, limit is %d", report.FilesScanned, maxAuditedFiles)
	}
	if !strings.Contains(strings.Join(report.Warnings, "\n"), "truncated") {
		t.Errorf("expected a truncation warning, got %v", report.Warnings)
	}
}
