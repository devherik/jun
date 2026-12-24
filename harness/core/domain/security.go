// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

import (
	"errors"
	"time"
)

var (
	ErrSandboxViolation = errors.New("access denied: target path is outside configured sandbox directory")
	ErrToolAccessDenied = errors.New("access denied: tool is disabled by user security policy")
)

type SandboxMode string

const (
	SandboxModeSandboxed SandboxMode = "SANDBOXED"
	SandboxModeFree      SandboxMode = "FREE"
)

// SecuritySettings defines global policies for sandbox isolation and tool execution.
type SecuritySettings struct {
	SandboxMode         SandboxMode `json:"sandbox_mode"`
	SandboxPath         string      `json:"sandbox_path"`
	AllowFileTools      bool        `json:"allow_file_tools"`
	AllowTerminalTool   bool        `json:"allow_terminal_tool"`
	RequireTerminalHITL bool        `json:"require_terminal_hitl"`
}

// DefaultSecuritySettings returns the secure-by-default settings.
func DefaultSecuritySettings() *SecuritySettings {
	return &SecuritySettings{
		SandboxMode:         SandboxModeSandboxed,
		SandboxPath:         ".",
		AllowFileTools:      true,
		AllowTerminalTool:   true,
		RequireTerminalHITL: true,
	}
}

// LockedDownSecuritySettings disables every native file and terminal tool. It is used when the
// user's stored policy cannot be read: falling back to the defaults could re-enable tools the user
// turned off.
func LockedDownSecuritySettings() *SecuritySettings {
	return &SecuritySettings{
		SandboxMode:         SandboxModeSandboxed,
		SandboxPath:         ".",
		AllowFileTools:      false,
		AllowTerminalTool:   false,
		RequireTerminalHITL: true,
	}
}

// SafeCommand represents a user-approved command or prefix pattern that bypasses HITL.
type SafeCommand struct {
	ID        string    `json:"id"`
	Pattern   string    `json:"pattern"`
	CreatedAt time.Time `json:"created_at"`
}

// DirectoryEntry represents an item in a directory listing.
type DirectoryEntry struct {
	Name  string `json:"name"`
	IsDir bool   `json:"is_dir"`
	Size  int64  `json:"size"`
}

// Standard tool definitions exposed to agents
var (
	ReadFileToolDefinition = ToolDefinition{
		Name:        "read_file",
		Description: "Read the full text content of a local file within the allowed workspace/sandbox.",
		InputSchema: `{
			"type": "object",
			"properties": {
				"path": {
					"type": "string",
					"description": "Relative or absolute path of the file to read"
				}
			},
			"required": ["path"]
		}`,
	}

	WriteFileToolDefinition = ToolDefinition{
		Name:        "write_file",
		Description: "Write text content to a local file within the allowed workspace/sandbox. Creates file and parent directories if they don't exist.",
		InputSchema: `{
			"type": "object",
			"properties": {
				"path": {
					"type": "string",
					"description": "Relative or absolute path of the file to write"
				},
				"content": {
					"type": "string",
					"description": "The exact content to write into the file"
				}
			},
			"required": ["path", "content"]
		}`,
	}

	ListDirectoryToolDefinition = ToolDefinition{
		Name:        "list_directory",
		Description: "List files and subdirectories located within a directory.",
		InputSchema: `{
			"type": "object",
			"properties": {
				"path": {
					"type": "string",
					"description": "Relative or absolute path of the directory to inspect (defaults to current directory if empty)"
				}
			}
		}`,
	}

	RunTerminalCommandToolDefinition = ToolDefinition{
		Name:        "run_terminal_command",
		Description: "Execute a shell/terminal command. Requires user Human-In-The-Loop approval unless the command is marked safe.",
		InputSchema: `{
			"type": "object",
			"properties": {
				"command": {
					"type": "string",
					"description": "The terminal command line to execute"
				},
				"cwd": {
					"type": "string",
					"description": "Optional working directory in which to execute the command"
				}
			},
			"required": ["command"]
		}`,
	}
)
