// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain_test

import (
	"testing"

	"github.com/devherik/jun/harness/core/domain"
)

func TestDefaultSecuritySettings(t *testing.T) {
	settings := domain.DefaultSecuritySettings()
	if settings.SandboxMode != domain.SandboxModeSandboxed {
		t.Errorf("expected default SandboxMode to be SANDBOXED, got %v", settings.SandboxMode)
	}
	if !settings.AllowFileTools {
		t.Errorf("expected default AllowFileTools to be true")
	}
	if !settings.AllowTerminalTool {
		t.Errorf("expected default AllowTerminalTool to be true")
	}
	if !settings.RequireTerminalHITL {
		t.Errorf("expected default RequireTerminalHITL to be true")
	}
}

func TestStandardToolDefinitions(t *testing.T) {
	tools := []domain.ToolDefinition{
		domain.ReadFileToolDefinition,
		domain.WriteFileToolDefinition,
		domain.ListDirectoryToolDefinition,
		domain.RunTerminalCommandToolDefinition,
	}

	for _, tool := range tools {
		if tool.Name == "" {
			t.Errorf("tool definition name cannot be empty")
		}
		if tool.Description == "" {
			t.Errorf("tool definition %s description cannot be empty", tool.Name)
		}
		if tool.InputSchema == "" {
			t.Errorf("tool definition %s schema cannot be empty", tool.Name)
		}
	}
}
