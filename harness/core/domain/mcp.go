// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

import (
	"errors"
	"maps"
	"slices"
	"strings"
	"time"
)

const MCPToolNamespaceSep = "__"

// NamespaceToolName qualifies a tool name with its owning MCP server ("server__tool").
func NamespaceToolName(serverName, toolName string) string {
	if serverName == "" {
		return toolName
	}
	return serverName + MCPToolNamespaceSep + toolName
}

// SplitNamespacedTool splits a "server__tool" identifier into its server and raw tool name.
// It returns ok=false when the name is not namespaced or either part is empty.
func SplitNamespacedTool(name string) (serverName, toolName string, ok bool) {
	srv, tool, found := strings.Cut(name, MCPToolNamespaceSep)
	if !found || srv == "" || tool == "" {
		return "", name, false
	}
	return srv, tool, true
}

var (
	ErrMcpServerUntrusted = errors.New("MCP server requires explicit user approval before execution")
	ErrMcpServerNotFound  = errors.New("MCP server not found")
)

type MCPTransport string

const (
	TransportStdio MCPTransport = "STDIO"
	TransportSSE   MCPTransport = "SSE"
)

type MCPTrustStatus string

const (
	TrustPendingAudit MCPTrustStatus = "PENDING_AUDIT"
	TrustTrusted      MCPTrustStatus = "TRUSTED"
	TrustBlocked      MCPTrustStatus = "BLOCKED"
)

// MCPServer represents user configuration for an external Model Context Protocol server.
type MCPServer struct {
	Name          string
	Transport     MCPTransport
	ExecutionPath string
	Args          []string
	Env           map[string]string
	Headers       map[string]string
	IsActive      bool
	TrustStatus   MCPTrustStatus
}

// blockedEnvKeys lists dynamic-linker and runtime code-injection environment variables that must
// never be overridden by an MCP server configuration.
var blockedEnvKeys = map[string]bool{
	"LD_PRELOAD":            true,
	"LD_LIBRARY_PATH":       true,
	"LD_AUDIT":              true,
	"LD_DEBUG":              true,
	"DYLD_INSERT_LIBRARIES": true,
	"DYLD_LIBRARY_PATH":     true,
	"DYLD_FRAMEWORK_PATH":   true,
	"NODE_OPTIONS":          true,
	"PYTHONSTARTUP":         true,
	"PYTHONPATH":            true,
	"RUBYOPT":               true,
	"PERL5OPT":              true,
	"BASH_ENV":              true,
	"ENV":                   true,
	"PROMPT_COMMAND":        true,
}

// IsBlockedEnvKey reports whether an environment variable name is invalid or forbidden for security.
func IsBlockedEnvKey(key string) bool {
	trimmed := strings.TrimSpace(key)
	if trimmed == "" || strings.ContainsAny(trimmed, "=\x00") {
		return true
	}
	return blockedEnvKeys[strings.ToUpper(trimmed)]
}

// blockedHeaderKeys lists HTTP framing/hop-by-hop headers that an MCP SSE configuration must not override.
var blockedHeaderKeys = map[string]bool{
	"HOST":              true,
	"CONTENT-LENGTH":    true,
	"TRANSFER-ENCODING": true,
	"CONNECTION":        true,
	"UPGRADE":           true,
}

// IsBlockedHeaderKey reports whether an HTTP header name is invalid or forbidden for SSE requests.
func IsBlockedHeaderKey(key string) bool {
	trimmed := strings.TrimSpace(key)
	if trimmed == "" || strings.ContainsAny(trimmed, ":\r\n\x00") {
		return true
	}
	return blockedHeaderKeys[strings.ToUpper(trimmed)]
}

// EffectiveTrust returns the server's trust status, treating an unset value as PENDING_AUDIT so a
// server can never skip the audit just because its status was never populated.
func (s *MCPServer) EffectiveTrust() MCPTrustStatus {
	if s.TrustStatus == "" {
		return TrustPendingAudit
	}
	return s.TrustStatus
}

// SameCommand reports whether s and other launch the same thing: transport, execution path,
// arguments, and environment variables. Trust is granted to a command, not to a server name.
func (s *MCPServer) SameCommand(other *MCPServer) bool {
	if s == nil || other == nil {
		return false
	}
	return s.Transport == other.Transport &&
		s.ExecutionPath == other.ExecutionPath &&
		slices.Equal(s.Args, other.Args) &&
		maps.Equal(s.Env, other.Env)
}

// ReconcileTrust decides the trust status a server keeps when its definition is saved again
// (from the UI or from config.json). Saving never raises trust — only an explicit TrustServer
// decision or a passing audit does:
//   - a BLOCKED server stays BLOCKED, whatever the new definition;
//   - a TRUSTED server stays TRUSTED only while it runs the same command, otherwise it goes back
//     to PENDING_AUDIT;
//   - a new server, or anything else, is PENDING_AUDIT.
//
// The trust status carried by incoming is ignored on purpose, so a caller cannot self-approve.
func ReconcileTrust(existing, incoming *MCPServer) MCPTrustStatus {
	if existing == nil {
		return TrustPendingAudit
	}
	switch existing.EffectiveTrust() {
	case TrustBlocked:
		return TrustBlocked
	case TrustTrusted:
		if existing.SameCommand(incoming) {
			return TrustTrusted
		}
	}
	return TrustPendingAudit
}

type AuditReport struct {
	RequiresNetwork bool
	RequiresShell   bool
	Warnings        []string
	// Entrypoint is the local source file the server runs, when there is one. Without it the
	// audit read none of the server's code (a package fetched by npx/uvx/docker, a compiled
	// binary, a module), so a clean report means nothing.
	Entrypoint   string
	FilesScanned int
}

// Audited reports whether the audit actually read the server's code.
func (r *AuditReport) Audited() bool {
	return r.Entrypoint != ""
}

type ToolApprovalStatus string

const (
	ApprovalPending  ToolApprovalStatus = "PENDING"
	ApprovalApproved ToolApprovalStatus = "APPROVED"
	ApprovalRejected ToolApprovalStatus = "REJECTED"
	// ApprovalExpired marks a request that got no decision: it timed out or the client went away.
	ApprovalExpired ToolApprovalStatus = "EXPIRED"
)

type ToolApproval struct {
	ID            string
	SessionID     string
	MCPServerName string
	ToolName      string
	Arguments     string
	Status        ToolApprovalStatus
	CreatedAt     time.Time
}
