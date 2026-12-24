// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"strings"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/google/uuid"
)

// toolCallPrefix marks the AGENT message that records a tool call; the client parses it.
const toolCallPrefix = domain.ToolCallPrefix

var RAGSearchToolDefinition = domain.ToolDefinition{
	Name:        "rag_search",
	Description: "Search the knowledge base / document store for context and facts matching the query.",
	InputSchema: `{
		"type": "object",
		"properties": {
			"query": {
				"type": "string",
				"description": "The search query to match against the document contents"
			},
			"limit": {
				"type": "integer",
				"description": "The maximum number of matches to return (default is 5)"
			}
		},
		"required": ["query"]
	}`,
}

var errRAGUnavailable = errors.New("rag_search is not available: no knowledge base is configured")

const circuitBreakerMessage = "CIRCUIT BREAKER: You just executed this exact tool with these exact arguments. You MUST use a different query, use a different tool, or synthesize your final response to the user based on what you already retrieved. Do not repeat this action."

// toolOutcome is what a tool call returns to the LLM (as the TOOL message) and to telemetry.
type toolOutcome struct {
	content string
	status  domain.ToolCallStatus
}

func succeeded(content string) toolOutcome {
	return toolOutcome{content: content, status: domain.StatusSuccess}
}

func failed(content string) toolOutcome {
	return toolOutcome{content: content, status: domain.StatusFailure}
}

// rejected is a call the user explicitly denied at the approval gate.
func rejected(reason string) toolOutcome {
	return toolOutcome{content: reason, status: domain.StatusRejected}
}

func outcomeOf(content string, err error) toolOutcome {
	if err != nil {
		return failed(err.Error())
	}
	return succeeded(content)
}

// toolCall is one invocation handed to a tool.
type toolCall struct {
	args     string // a JSON object, see normalizeToolArgs
	settings *domain.SecuritySettings
	// approve asks the user to approve this call and blocks until they answer; see requestToolApproval.
	approve func(serverName, rejectedReason string) (denied toolOutcome, approved bool)
}

// decodeArgs unmarshals the call arguments into dst; on failure it returns the outcome that asks
// the LLM to correct them.
func decodeArgs(def domain.ToolDefinition, call toolCall, dst any) (toolOutcome, bool) {
	if err := json.Unmarshal([]byte(call.args), dst); err != nil {
		return failed(invalidToolArgs(def.Name, err)), false
	}
	return toolOutcome{}, true
}

// nativeTool is a tool the daemon implements in-process. A native tool shadows any MCP tool of
// the same name.
type nativeTool interface {
	definition() domain.ToolDefinition
	// unavailable returns why the tool cannot run under settings, or nil when it can. Only
	// available tools are offered to the LLM; a call to an unavailable one gets the reason back.
	unavailable(settings *domain.SecuritySettings) error
	execute(ctx context.Context, call toolCall) toolOutcome
}

// newNativeTools registers the native tools whose backends are wired. rag_search is always
// registered, so a call to it without a knowledge base gets an explanation instead of being
// routed to MCP.
func newNativeTools(rag RAGSearcher, std StandardToolExecutor, security SafeCommandReader) []nativeTool {
	tools := []nativeTool{ragSearchTool{repo: rag}}
	if std != nil {
		tools = append(tools,
			readFileTool{files: std},
			writeFileTool{files: std},
			listDirectoryTool{files: std},
			terminalTool{exec: std, security: security},
		)
	}
	return tools
}

func (uc *ExecuteAgentWorkflowUseCase) nativeTool(name string) nativeTool {
	for _, t := range uc.nativeTools {
		if t.definition().Name == name {
			return t
		}
	}
	return nil
}

// offeredTools lists the tools sent to the LLM: the agent's own definitions first, then the
// available native tools, then the tools of running MCP servers. On a name clash the earlier
// definition wins.
func (uc *ExecuteAgentWorkflowUseCase) offeredTools(ctx context.Context, agentTools []domain.ToolDefinition, settings *domain.SecuritySettings) []domain.ToolDefinition {
	var offered []domain.ToolDefinition
	seen := make(map[string]bool)
	add := func(defs ...domain.ToolDefinition) {
		for _, d := range defs {
			if !seen[d.Name] {
				seen[d.Name] = true
				offered = append(offered, d)
			}
		}
	}

	add(agentTools...)
	for _, t := range uc.nativeTools {
		if t.unavailable(settings) == nil {
			add(t.definition())
		}
	}
	if mcpTools, err := uc.mcpTools.ListActiveTools(ctx); err == nil {
		add(mcpTools...)
	}
	return offered
}

// dispatch runs a tool call on its native tool or, for any other name, on an MCP server.
func (r *workflowRun) dispatch(ctx context.Context, name, args string, argsErr error) toolOutcome {
	// Circuit breaker against repeated identical tool calls.
	signature := name + "|" + args
	if r.seenCalls[signature] {
		return failed(circuitBreakerMessage)
	}
	r.seenCalls[signature] = true

	if argsErr != nil {
		return failed(invalidToolArgs(name, argsErr))
	}

	call := toolCall{
		args:     args,
		settings: r.settings,
		approve: func(serverName, rejectedReason string) (toolOutcome, bool) {
			return r.uc.requestToolApproval(ctx, r.req, serverName, name, args, rejectedReason)
		},
	}
	if tool := r.uc.nativeTool(name); tool != nil {
		if err := tool.unavailable(r.settings); err != nil {
			return failed(err.Error())
		}
		return tool.execute(ctx, call)
	}
	return r.executeMCP(ctx, name, call)
}

// executeMCP runs a tool on the MCP server that exposes it, after validating the tool exists and
// obtaining the user's approval.
func (r *workflowRun) executeMCP(ctx context.Context, name string, call toolCall) toolOutcome {
	server, rawTool, ok := r.uc.resolveMCPTool(ctx, name, r.req.Agent)
	if !ok {
		return failed(fmt.Sprintf("Unknown tool %q: no active MCP server provides this tool", name))
	}

	if denied, approved := call.approve(server, "Tool execution rejected by user"); !approved {
		return denied
	}

	res, err := r.uc.mcpExecutor.ExecuteTool(ctx, server, rawTool, call.args)
	switch {
	case err != nil:
		return failed(err.Error())
	case res == nil:
		return succeeded("")
	case res.IsError:
		return failed(res.Content)
	default:
		return succeeded(res.Content)
	}
}

// resolveMCPTool resolves a tool call name ("server__tool" or bare tool name) to its target MCP
// server and raw tool name. When a real MCPToolCatalog is wired, any tool not in the catalog and
// not explicitly declared in agent.AllowedTools is rejected (ok=false) before asking for approval.
func (uc *ExecuteAgentWorkflowUseCase) resolveMCPTool(ctx context.Context, toolName string, agent *domain.Agent) (string, string, bool) {
	if server, rawTool, ok := uc.mcpTools.ResolveTool(ctx, toolName); ok {
		return server, rawTool, true
	}
	if agent != nil {
		for _, t := range agent.AllowedTools {
			if t.Name == toolName {
				return agent.Name, toolName, true
			}
		}
	}
	if _, unwired := uc.mcpTools.(noMCPTools); unwired {
		fallback := ""
		if agent != nil {
			fallback = agent.Name
		}
		return fallback, toolName, true
	}
	return "", "", false
}

type ragSearchTool struct{ repo RAGSearcher }

func (ragSearchTool) definition() domain.ToolDefinition { return RAGSearchToolDefinition }

func (t ragSearchTool) unavailable(*domain.SecuritySettings) error {
	if t.repo == nil {
		return errRAGUnavailable
	}
	return nil
}

func (t ragSearchTool) execute(ctx context.Context, call toolCall) toolOutcome {
	var args struct {
		Query string `json:"query"`
		Limit int    `json:"limit"`
	}
	if out, ok := decodeArgs(t.definition(), call, &args); !ok {
		return out
	}
	if args.Limit <= 0 {
		args.Limit = 5
	}
	results, err := t.repo.Search(ctx, args.Query, args.Limit)
	if err != nil {
		return failed(fmt.Sprintf("Error performing RAG search: %v", err))
	}
	resultsJSON, _ := json.Marshal(results)
	return succeeded(string(resultsJSON))
}

func fileToolsUnavailable(settings *domain.SecuritySettings) error {
	if !settings.AllowFileTools {
		return domain.ErrToolAccessDenied
	}
	return nil
}

type readFileTool struct{ files StandardToolExecutor }

func (readFileTool) definition() domain.ToolDefinition { return domain.ReadFileToolDefinition }

func (readFileTool) unavailable(s *domain.SecuritySettings) error { return fileToolsUnavailable(s) }

func (t readFileTool) execute(ctx context.Context, call toolCall) toolOutcome {
	var args struct {
		Path string `json:"path"`
	}
	if out, ok := decodeArgs(t.definition(), call, &args); !ok {
		return out
	}
	return outcomeOf(t.files.ReadFile(ctx, args.Path, call.settings))
}

type writeFileTool struct{ files StandardToolExecutor }

func (writeFileTool) definition() domain.ToolDefinition { return domain.WriteFileToolDefinition }

func (writeFileTool) unavailable(s *domain.SecuritySettings) error { return fileToolsUnavailable(s) }

func (t writeFileTool) execute(ctx context.Context, call toolCall) toolOutcome {
	var args struct {
		Path    string `json:"path"`
		Content string `json:"content"`
	}
	if out, ok := decodeArgs(t.definition(), call, &args); !ok {
		return out
	}
	if err := t.files.WriteFile(ctx, args.Path, args.Content, call.settings); err != nil {
		return failed(err.Error())
	}
	return succeeded(fmt.Sprintf("Successfully wrote %d bytes to %s", len(args.Content), args.Path))
}

type listDirectoryTool struct{ files StandardToolExecutor }

func (listDirectoryTool) definition() domain.ToolDefinition {
	return domain.ListDirectoryToolDefinition
}

func (listDirectoryTool) unavailable(s *domain.SecuritySettings) error {
	return fileToolsUnavailable(s)
}

func (t listDirectoryTool) execute(ctx context.Context, call toolCall) toolOutcome {
	var args struct {
		Path string `json:"path"`
	}
	if out, ok := decodeArgs(t.definition(), call, &args); !ok {
		return out
	}
	entries, err := t.files.ListDirectory(ctx, args.Path, call.settings)
	if err != nil {
		return failed(err.Error())
	}
	entriesJSON, _ := json.Marshal(entries)
	return succeeded(string(entriesJSON))
}

type terminalTool struct {
	exec     StandardToolExecutor
	security SafeCommandReader // optional: without it no command is allowlisted
}

func (terminalTool) definition() domain.ToolDefinition {
	return domain.RunTerminalCommandToolDefinition
}

func (terminalTool) unavailable(s *domain.SecuritySettings) error {
	if !s.AllowTerminalTool {
		return domain.ErrToolAccessDenied
	}
	return nil
}

func (t terminalTool) execute(ctx context.Context, call toolCall) toolOutcome {
	var args struct {
		Command string `json:"command"`
		Cwd     string `json:"cwd"`
	}
	if out, ok := decodeArgs(t.definition(), call, &args); !ok {
		return out
	}
	if !t.runsWithoutApproval(ctx, args.Command, call.settings) {
		if denied, approved := call.approve("terminal", "Terminal command execution rejected by user"); !approved {
			return denied
		}
	}
	return outcomeOf(t.exec.RunCommand(ctx, args.Command, args.Cwd, call.settings))
}

func (t terminalTool) runsWithoutApproval(ctx context.Context, command string, settings *domain.SecuritySettings) bool {
	if !settings.RequireTerminalHITL {
		return true
	}
	if t.security == nil {
		return false
	}
	// On lookup errors the command stays unsafe and goes through approval.
	safeCommands, err := t.security.ListSafeCommands(ctx)
	return err == nil && domain.IsCommandAllowlisted(command, safeCommands)
}

// noMCPExecutor stands in for an unwired MCP executor.
type noMCPExecutor struct{}

func (noMCPExecutor) ExecuteTool(context.Context, string, string, string) (*MCPResult, error) {
	return nil, ErrNoMCPExecutor
}

// noMCPTools stands in for an unwired MCP tool catalog: no server is running.
type noMCPTools struct{}

func (noMCPTools) GetRunningServers(context.Context) ([]string, error) { return nil, nil }

func (noMCPTools) GetServerTools(context.Context, string) ([]domain.ToolDefinition, error) {
	return nil, nil
}

func (noMCPTools) ListActiveTools(context.Context) ([]domain.ToolDefinition, error) {
	return nil, nil
}

func (noMCPTools) ResolveTool(context.Context, string) (string, string, bool) {
	return "", "", false
}

// normalizeToolArgs returns the tool arguments as a JSON object. Missing arguments become "{}";
// anything that is not a JSON object is rejected (and replaced by "{}" for persistence) so it is
// neither stored as a broken tool_call: message nor handed to a tool as empty arguments.
func normalizeToolArgs(raw string) (string, error) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" || trimmed == "null" {
		return "{}", nil
	}
	var obj map[string]any
	if err := json.Unmarshal([]byte(trimmed), &obj); err != nil {
		return "{}", fmt.Errorf("arguments must be a JSON object: %w", err)
	}
	return trimmed, nil
}

// invalidToolArgs is the tool result returned to the LLM for arguments it must correct.
func invalidToolArgs(toolName string, err error) string {
	return fmt.Sprintf("Invalid arguments for tool %q: %v. Retry with arguments matching the tool's input schema.", toolName, err)
}

// ToolApprovalTimeout bounds how long a workflow waits for the user to answer a tool approval.
const ToolApprovalTimeout = 10 * time.Minute

// requestToolApproval asks the user to approve a tool call and blocks until they answer, the
// approval times out, or ctx is cancelled. It fails closed: when the request cannot be recorded
// or no verdict arrives, the call is blocked. When the call is not approved, the returned outcome
// is the tool result for the LLM: StatusRejected only when the user explicitly denied it, and
// StatusFailure when the system could not obtain a verdict (the user never said no).
func (uc *ExecuteAgentWorkflowUseCase) requestToolApproval(
	ctx context.Context,
	req ExecuteWorkflowRequest,
	serverName, toolName, toolArgs, rejectedReason string,
) (denied toolOutcome, approved bool) {
	if uc.approvals == nil || uc.approvalGate == nil {
		return failed("Tool execution blocked: user approval is required but the approval gate is unavailable"), false
	}

	approval := &domain.ToolApproval{
		ID:            uuid.NewString(),
		SessionID:     req.SessionID,
		MCPServerName: serverName,
		ToolName:      toolName,
		Arguments:     toolArgs,
		Status:        domain.ApprovalPending,
		CreatedAt:     time.Now(),
	}
	if err := uc.approvals.SaveApproval(ctx, approval); err != nil {
		return failed(fmt.Sprintf("Tool execution blocked: failed to record the approval request: %v", err)), false
	}

	// Register before notifying the client so an immediate verdict is never dropped.
	uc.approvalGate.Register(approval.ID)
	if err := req.Stream.OnToolApprovalRequired(approval.ID, serverName, toolName, toolArgs); err != nil {
		return failed(fmt.Sprintf("Tool approval notification failed: %v", err)), false
	}

	waitCtx, cancel := context.WithTimeout(ctx, ToolApprovalTimeout)
	defer cancel()
	approved, waitErr := uc.approvalGate.Wait(waitCtx, approval.ID)

	denied = rejected(rejectedReason)
	approval.Status = domain.ApprovalRejected
	switch {
	case waitErr != nil:
		approved = false
		approval.Status = domain.ApprovalExpired
		denied = failed(fmt.Sprintf("Tool execution blocked: no approval decision received (%v)", waitErr))
	case approved:
		approval.Status = domain.ApprovalApproved
		denied = toolOutcome{}
	}

	// Persist the verdict even when the client disconnected and ctx is already cancelled.
	if err := uc.approvals.SaveApproval(context.WithoutCancel(ctx), approval); err != nil {
		slog.Error("failed to persist tool approval verdict", "approval_id", approval.ID, "status", approval.Status, "err", err)
	}
	return denied, approved
}
