// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp_test

import (
	"context"
	"slices"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/infrastructure/mcp"
)

// TestServerManager_ToolCollisionNamespacingAndStopIsolation verifies IMP-5 and IMP-7:
//   - Colliding tool names across multiple active servers are exposed as "server__tool" in ListActiveTools.
//   - ResolveTool resolves "server__tool" to (server, rawTool, true) and refuses ambiguous bare names.
//   - ExecuteTool routes "server__tool" and sends the raw tool name to the target MCP server.
//   - Stopping one server does not erase the routing entry of another server exposing the same tool name.
func TestServerManager_ToolCollisionNamespacingAndStopIsolation(t *testing.T) {
	bin := buildLifecycleMockServer(t)
	ctx := context.Background()
	manager := mcp.NewServerManager(nil)

	srvA := &domain.MCPServer{
		Name:          "alpha",
		Transport:     domain.TransportStdio,
		ExecutionPath: bin,
		IsActive:      true,
		TrustStatus:   domain.TrustTrusted,
	}
	srvB := &domain.MCPServer{
		Name:          "beta",
		Transport:     domain.TransportStdio,
		ExecutionPath: bin,
		IsActive:      true,
		TrustStatus:   domain.TrustTrusted,
	}

	if err := manager.StartServer(ctx, srvA); err != nil {
		t.Fatalf("StartServer(alpha): %v", err)
	}
	t.Cleanup(func() { _ = manager.StopServer(ctx, "alpha") })

	if err := manager.StartServer(ctx, srvB); err != nil {
		t.Fatalf("StartServer(beta): %v", err)
	}
	t.Cleanup(func() { _ = manager.StopServer(ctx, "beta") })

	// 1. Both servers expose "ping" and "crash": ListActiveTools must namespace collisions as server__tool.
	activeTools, err := manager.ListActiveTools(ctx)
	if err != nil {
		t.Fatalf("ListActiveTools: %v", err)
	}
	var toolNames []string
	for _, td := range activeTools {
		toolNames = append(toolNames, td.Name)
	}
	for _, want := range []string{"alpha__ping", "beta__ping", "alpha__crash", "beta__crash"} {
		if !slices.Contains(toolNames, want) {
			t.Errorf("expected ListActiveTools to contain %q, got %v", want, toolNames)
		}
	}

	// 2. GetServerTools still returns raw per-server tool names for UI display.
	alphaTools, err := manager.GetServerTools(ctx, "alpha")
	if err != nil {
		t.Fatalf("GetServerTools(alpha): %v", err)
	}
	if len(alphaTools) == 0 || alphaTools[0].Name != "ping" {
		t.Errorf("expected raw tool name 'ping' in GetServerTools, got %+v", alphaTools)
	}

	// 3. ResolveTool resolves namespaced names and rejects ambiguous bare names or unknown tools.
	if srv, raw, ok := manager.ResolveTool(ctx, "alpha__ping"); !ok || srv != "alpha" || raw != "ping" {
		t.Errorf("ResolveTool(alpha__ping) = (%q, %q, %v), want (alpha, ping, true)", srv, raw, ok)
	}
	if srv, raw, ok := manager.ResolveTool(ctx, "beta__ping"); !ok || srv != "beta" || raw != "ping" {
		t.Errorf("ResolveTool(beta__ping) = (%q, %q, %v), want (beta, ping, true)", srv, raw, ok)
	}
	if srv, raw, ok := manager.ResolveTool(ctx, "ping"); ok {
		t.Errorf("ResolveTool(ping) with two servers exposing ping should be ambiguous (ok=false), got (%q, %q, %v)", srv, raw, ok)
	}
	if srv, raw, ok := manager.ResolveTool(ctx, "nonexistent_tool"); ok {
		t.Errorf("ResolveTool(nonexistent_tool) should be false, got (%q, %q, %v)", srv, raw, ok)
	}

	// 4. ExecuteTool with namespaced tool name routes to the target server and sends raw tool name.
	resA, err := manager.ExecuteTool(ctx, "", "alpha__ping", `{}`)
	if err != nil || resA.Content != "pong" {
		t.Fatalf("ExecuteTool(alpha__ping) = (%+v, %v), want pong", resA, err)
	}
	resB, err := manager.ExecuteTool(ctx, "", "beta__ping", `{}`)
	if err != nil || resB.Content != "pong" {
		t.Fatalf("ExecuteTool(beta__ping) = (%+v, %v), want pong", resB, err)
	}

	// 5. Stopping beta must NOT delete alpha's routing for "ping".
	if err := manager.StopServer(ctx, "beta"); err != nil {
		t.Fatalf("StopServer(beta): %v", err)
	}

	if srv, raw, ok := manager.ResolveTool(ctx, "ping"); !ok || srv != "alpha" || raw != "ping" {
		t.Errorf("after stopping beta, ResolveTool(ping) = (%q, %q, %v), want (alpha, ping, true)", srv, raw, ok)
	}
	if srv, raw, ok := manager.ResolveTool(ctx, "alpha__ping"); !ok || srv != "alpha" || raw != "ping" {
		t.Errorf("after stopping beta, ResolveTool(alpha__ping) = (%q, %q, %v), want (alpha, ping, true)", srv, raw, ok)
	}

	resAfterStop, err := manager.ExecuteTool(ctx, "", "ping", `{}`)
	if err != nil || resAfterStop.Content != "pong" {
		t.Fatalf("after stopping beta, ExecuteTool(\"\", \"ping\") failed (route was erased!): res=%+v err=%v", resAfterStop, err)
	}
}
