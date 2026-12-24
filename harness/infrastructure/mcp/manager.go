// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp

import (
	"context"
	"fmt"
	"log/slog"
	"slices"
	"strings"
	"sync"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

// defaultHandshakeTimeout bounds the MCP initialize/tools-list handshake of a starting server, so a
// server that never answers cannot hang its caller even when the caller's ctx has no deadline.
const defaultHandshakeTimeout = 30 * time.Second

// defaultToolExecutionTimeout bounds tool execution if the caller does not specify a context deadline.
const defaultToolExecutionTimeout = 60 * time.Second

// ServerManager coordinates active stdio/SSE connections, implementing usecase.MCPServerManager and usecase.MCPServerExecutor.
type ServerManager struct {
	mu         sync.RWMutex
	clients    map[string]MCPClient
	starting   map[string]chan struct{} // closed when the in-flight StartServer for that name ends
	serverRepo usecase.MCPServerRepository
	tools      map[string][]domain.ToolDefinition

	handshakeTimeout time.Duration
}

// NewServerManager creates a new ServerManager.
func NewServerManager(serverRepo usecase.MCPServerRepository) *ServerManager {
	return &ServerManager{
		clients:          make(map[string]MCPClient),
		starting:         make(map[string]chan struct{}),
		serverRepo:       serverRepo,
		tools:            make(map[string][]domain.ToolDefinition),
		handshakeTimeout: defaultHandshakeTimeout,
	}
}

// StartServer starts a server client if it's not already running, performs handshake, and caches discovered tools.
//
// The manager lock is held only to check and update the registry, never during the audit, process
// start or handshake: a slow or silent server used to block every other workflow and the UI. A
// concurrent StartServer for the same name waits for the in-flight one and re-checks its outcome.
func (m *ServerManager) StartServer(ctx context.Context, server *domain.MCPServer) error {
	for {
		m.mu.Lock()
		if _, ok := m.clients[server.Name]; ok {
			m.mu.Unlock()
			return nil
		}
		inFlight, isStarting := m.starting[server.Name]
		if !isStarting {
			done := make(chan struct{})
			m.starting[server.Name] = done
			m.mu.Unlock()

			client, tools, err := m.launch(ctx, server)

			m.mu.Lock()
			if err == nil {
				m.clients[server.Name] = client
				m.tools[server.Name] = tools
			}
			delete(m.starting, server.Name)
			m.mu.Unlock()
			close(done)
			return err
		}
		m.mu.Unlock()

		select {
		case <-inFlight: // loop: it may have failed, in which case this call tries itself
		case <-ctx.Done():
			return ctx.Err()
		}
	}
}

// launch audits, starts and handshakes a server without holding the manager lock.
func (m *ServerManager) launch(ctx context.Context, server *domain.MCPServer) (MCPClient, []domain.ToolDefinition, error) {
	// MCP Security checks. Fail closed: an unset status is audited, an audit that cannot run
	// refuses the server, and unknown statuses are rejected.
	switch server.EffectiveTrust() {
	case domain.TrustBlocked:
		return nil, nil, fmt.Errorf("%w: MCP server %q is blocked by user security policy", domain.ErrMcpServerUntrusted, server.Name)
	case domain.TrustPendingAudit:
		report, err := AuditServerCode(server.ExecutionPath, server.Args)
		if err != nil {
			return nil, nil, fmt.Errorf("%w: code audit failed for MCP server %q: %v", domain.ErrMcpServerUntrusted, server.Name, err)
		}
		if report.RequiresNetwork || report.RequiresShell {
			return nil, nil, fmt.Errorf("%w: MCP server %q requires network or shell access", domain.ErrMcpServerUntrusted, server.Name)
		}
		if !report.Audited() {
			// Nothing the server runs was read (npx/uvx/docker, a binary): a clean report is
			// not evidence of safety, so it stays pending until the user trusts it.
			return nil, nil, fmt.Errorf("%w: MCP server %q cannot be audited (no local source entrypoint); trust it explicitly to run it", domain.ErrMcpServerUntrusted, server.Name)
		}
		// Audited, no network or shell required: promote to trusted
		server.TrustStatus = domain.TrustTrusted
		if m.serverRepo != nil {
			_ = m.serverRepo.SaveServer(ctx, server)
		}
	case domain.TrustTrusted:
	default:
		return nil, nil, fmt.Errorf("%w: MCP server %q has unknown trust status %q", domain.ErrMcpServerUntrusted, server.Name, server.TrustStatus)
	}

	var client MCPClient
	switch server.Transport {
	case domain.TransportStdio:
		client = NewStdioClient(server)
	case domain.TransportSSE:
		client = NewSSEClient(server)
	default:
		return nil, nil, fmt.Errorf("unsupported transport type: %s", server.Transport)
	}

	if err := client.Start(ctx); err != nil {
		return nil, nil, fmt.Errorf("failed to start MCP client: %w", err)
	}

	handshakeCtx, cancel := context.WithTimeout(ctx, m.handshakeTimeout)
	defer cancel()

	// Perform protocol initialization handshake
	if err := client.Initialize(handshakeCtx); err != nil {
		if handshakeCtx.Err() != nil {
			_ = client.Stop(ctx)
			return nil, nil, fmt.Errorf("mcp handshake timed out for server %q: %w", server.Name, handshakeCtx.Err())
		}
		slog.Warn("MCP initialization warning", "server", server.Name, "error", err)
	}

	// Discover available tools; StartServer caches them once the client is registered
	tools, err := client.ListTools(handshakeCtx)
	if err != nil {
		if handshakeCtx.Err() != nil {
			_ = client.Stop(ctx)
			return nil, nil, fmt.Errorf("mcp tool discovery timed out for server %q: %w", server.Name, handshakeCtx.Err())
		}
		slog.Warn("MCP tool discovery warning", "server", server.Name, "error", err)
		tools = nil
	}

	return client, tools, nil
}

// StopServer halts a running server, unregisters its tools, and removes it from the active clients registry.
func (m *ServerManager) StopServer(ctx context.Context, name string) error {
	m.mu.Lock()
	client, ok := m.clients[name]
	if !ok {
		m.mu.Unlock()
		return nil
	}
	delete(m.clients, name)
	delete(m.tools, name)
	m.mu.Unlock()

	if err := client.Stop(ctx); err != nil {
		return fmt.Errorf("failed to stop MCP client: %w", err)
	}
	return nil
}

// GetRunningServers returns the list of names of running servers in deterministic order.
func (m *ServerManager) GetRunningServers(ctx context.Context) ([]string, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()

	var names []string
	for k := range m.clients {
		names = append(names, k)
	}
	slices.Sort(names)
	return names, nil
}

// GetServerTools returns the discovered tools for a specific active server.
func (m *ServerManager) GetServerTools(ctx context.Context, serverName string) ([]domain.ToolDefinition, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()
	return m.tools[serverName], nil
}

// ListActiveTools returns all discovered tools aggregated across all active servers.
// Tools whose raw name is exposed by more than one active server are namespaced as "server__tool"
// so no tool is overwritten or shadowed across servers.
func (m *ServerManager) ListActiveTools(ctx context.Context) ([]domain.ToolDefinition, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()

	var serverNames []string
	counts := make(map[string]int)
	for serverName := range m.clients {
		serverNames = append(serverNames, serverName)
		for _, t := range m.tools[serverName] {
			counts[t.Name]++
		}
	}
	slices.Sort(serverNames)

	var allTools []domain.ToolDefinition
	for _, serverName := range serverNames {
		for _, t := range m.tools[serverName] {
			if counts[t.Name] > 1 {
				t.Name = domain.NamespaceToolName(serverName, t.Name)
			}
			allTools = append(allTools, t)
		}
	}
	return allTools, nil
}

// ResolveTool maps a tool identifier ("server__tool" or an unambiguous bare tool name) to its
// active MCP server and raw tool name. It returns ok=false when no active server exposes the tool
// or when a bare name is ambiguous across multiple active servers.
func (m *ServerManager) ResolveTool(ctx context.Context, name string) (string, string, bool) {
	m.mu.RLock()
	defer m.mu.RUnlock()
	return m.resolveLocked(name)
}

func (m *ServerManager) resolveLocked(name string) (string, string, bool) {
	// 1. Check explicit "server__tool" prefix against active servers.
	for serverName, serverTools := range m.tools {
		prefix := serverName + domain.MCPToolNamespaceSep
		if strings.HasPrefix(name, prefix) {
			raw := strings.TrimPrefix(name, prefix)
			if slices.ContainsFunc(serverTools, func(t domain.ToolDefinition) bool { return t.Name == raw }) {
				return serverName, raw, true
			}
		}
	}

	// 2. Check unambiguous bare tool name across active servers.
	var matchedServer string
	var matches int
	for serverName, serverTools := range m.tools {
		if slices.ContainsFunc(serverTools, func(t domain.ToolDefinition) bool { return t.Name == name }) {
			matchedServer = serverName
			matches++
		}
	}
	if matches == 1 {
		return matchedServer, name, true
	}
	return "", "", false
}

// ExecuteTool forwards a tool call request to the correct server client, auto-routing by toolName and auto-starting if needed.
func (m *ServerManager) ExecuteTool(ctx context.Context, serverName string, toolName string, arguments string) (*usecase.MCPResult, error) {
	if _, hasDeadline := ctx.Deadline(); !hasDeadline {
		var cancel context.CancelFunc
		ctx, cancel = context.WithTimeout(ctx, defaultToolExecutionTimeout)
		defer cancel()
	}

	m.mu.RLock()
	if serverName == "" || m.clients[serverName] == nil {
		if resolvedSrv, rawTool, ok := m.resolveLocked(toolName); ok {
			serverName = resolvedSrv
			toolName = rawTool
		} else if srv, raw, ok := domain.SplitNamespacedTool(toolName); ok && serverName == "" {
			serverName = srv
			toolName = raw
		}
	} else if prefix := serverName + domain.MCPToolNamespaceSep; strings.HasPrefix(toolName, prefix) {
		toolName = strings.TrimPrefix(toolName, prefix)
	}
	client, ok := m.clients[serverName]
	m.mu.RUnlock()

	// A server that crashed or closed its stream is dropped and restarted below.
	if ok && !client.Alive() {
		_ = m.StopServer(ctx, serverName)
		ok = false
	}

	if !ok {
		if m.serverRepo == nil {
			return nil, fmt.Errorf("mcp server %q is not running and no server repo is configured", serverName)
		}
		if serverName == "" {
			return nil, fmt.Errorf("could not route tool %q to an active MCP server", toolName)
		}
		server, err := m.serverRepo.GetServer(ctx, serverName)
		if err != nil {
			return nil, fmt.Errorf("mcp server %q not found in configurations: %w", serverName, err)
		}
		// The LLM picks the server name: never auto-start one the user has not enabled.
		if !server.IsActive {
			return nil, fmt.Errorf("mcp server %q is not active", serverName)
		}

		if err := m.StartServer(ctx, server); err != nil {
			return nil, fmt.Errorf("failed to start mcp server %q: %w", serverName, err)
		}

		m.mu.RLock()
		client = m.clients[serverName]
		m.mu.RUnlock()
	}

	if client == nil {
		return nil, fmt.Errorf("mcp server client %q is nil", serverName)
	}

	return client.Execute(ctx, toolName, arguments)
}
