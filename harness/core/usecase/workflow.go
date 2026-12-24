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
	"sync"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/google/uuid"
)

var (
	ErrWorkflowMaxLoopsReached = errors.New("maximum workflow iteration loop reached")
	ErrInvalidWorkflowRequest  = errors.New("invalid workflow request")
)

type ExecuteWorkflowRequest struct {
	SessionID     string
	Agent         *domain.Agent
	ModelOverride string
	UserPrompt    string
	Stream        WorkflowEventStream
	MaxLoops      int
	ContextPolicy *ContextPolicy
}

// WorkflowDeps wires ExecuteAgentWorkflowUseCase. Sessions, Providers, Telemetry and LLM are
// required. Every other dependency is optional, and leaving it out has a defined effect:
//
//   - Models: the active model is not looked up; the provider's default model is used.
//   - MCPExecutor: calls routed to MCP fail with ErrNoMCPExecutor.
//   - MCPTools: no MCP tools are offered, and MCP calls go to the server named after the agent.
//   - RAG: rag_search is not offered, and calls to it report that no knowledge base exists.
//   - Approvals or ApprovalGate: every call that needs the user's approval is refused.
//   - Security: the default security settings apply, with no safe commands.
//   - StandardTools: the native file and terminal tools do not exist, so calls with their
//     names are routed to MCP like any other tool.
//   - ContextPolicy: DefaultContextPolicy(). Guardrail: domain.NewInputGuardrail().
type WorkflowDeps struct {
	Sessions  WorkflowSessionStore
	Providers ActiveProviderReader
	Telemetry TelemetryRecorder
	LLM       LLMClient

	Models        ModelLister
	MCPExecutor   MCPServerExecutor
	MCPTools      MCPToolCatalog
	RAG           RAGSearcher
	Approvals     ToolApprovalWriter
	ApprovalGate  ToolApprovalGate
	Security      SecuritySettingsReader
	StandardTools StandardToolExecutor
	ContextPolicy *ContextPolicy
	Guardrail     *domain.InputGuardrail
}

// ErrMissingDependency is returned by NewExecuteAgentWorkflowUseCase for an unset required dependency.
var ErrMissingDependency = errors.New("missing required dependency")

// ErrNoMCPExecutor is the result of a call routed to MCP when no MCP executor is wired.
var ErrNoMCPExecutor = errors.New("no MCP executor is available")

// ErrSessionBusy is returned when a workflow is already running for the specified session.
var ErrSessionBusy = errors.New("session is currently executing another workflow")

type ExecuteAgentWorkflowUseCase struct {
	sessions      WorkflowSessionStore
	providers     ActiveProviderReader
	telemetry     TelemetryRecorder
	llm           LLMClient
	models        ModelLister // optional, see resolveModel
	mcpExecutor   MCPServerExecutor
	mcpTools      MCPToolCatalog
	approvals     ToolApprovalWriter     // optional, see requestToolApproval
	approvalGate  ToolApprovalGate       // optional, see requestToolApproval
	security      SecuritySettingsReader // optional, see loadSecuritySettings
	nativeTools   []nativeTool
	contextPolicy ContextPolicy
	guardrail     *domain.InputGuardrail

	sessionLocksMu sync.Mutex
	sessionLocks   map[string]*sessionLockEntry
}

type sessionLockEntry struct {
	mu       sync.Mutex
	refCount int
}

func NewExecuteAgentWorkflowUseCase(deps WorkflowDeps) (*ExecuteAgentWorkflowUseCase, error) {
	switch {
	case deps.Sessions == nil:
		return nil, fmt.Errorf("%w: Sessions", ErrMissingDependency)
	case deps.Providers == nil:
		return nil, fmt.Errorf("%w: Providers", ErrMissingDependency)
	case deps.Telemetry == nil:
		return nil, fmt.Errorf("%w: Telemetry", ErrMissingDependency)
	case deps.LLM == nil:
		return nil, fmt.Errorf("%w: LLM", ErrMissingDependency)
	}

	var safeCommands SafeCommandReader
	if sc, ok := deps.Security.(SafeCommandReader); ok {
		safeCommands = sc
	}

	uc := &ExecuteAgentWorkflowUseCase{
		sessions:      deps.Sessions,
		providers:     deps.Providers,
		telemetry:     deps.Telemetry,
		llm:           deps.LLM,
		models:        deps.Models,
		mcpExecutor:   deps.MCPExecutor,
		mcpTools:      deps.MCPTools,
		approvals:     deps.Approvals,
		approvalGate:  deps.ApprovalGate,
		security:      deps.Security,
		nativeTools:   newNativeTools(deps.RAG, deps.StandardTools, safeCommands),
		contextPolicy: DefaultContextPolicy(),
		guardrail:     deps.Guardrail,
		sessionLocks:  make(map[string]*sessionLockEntry),
	}
	if uc.mcpExecutor == nil {
		uc.mcpExecutor = noMCPExecutor{}
	}
	if uc.mcpTools == nil {
		uc.mcpTools = noMCPTools{}
	}
	if deps.ContextPolicy != nil {
		uc.contextPolicy = *deps.ContextPolicy
	}
	if uc.guardrail == nil {
		uc.guardrail = domain.NewInputGuardrail()
	}
	return uc, nil
}

// acquireSessionLock attempts to acquire the execution lock for a given session.
// It fails fast with ErrSessionBusy if another workflow is already executing for that session.
func (uc *ExecuteAgentWorkflowUseCase) acquireSessionLock(sessionID string) (func(), error) {
	if sessionID == "" {
		return func() {}, nil
	}

	uc.sessionLocksMu.Lock()
	entry, ok := uc.sessionLocks[sessionID]
	if !ok {
		entry = &sessionLockEntry{}
		uc.sessionLocks[sessionID] = entry
	}
	entry.refCount++
	uc.sessionLocksMu.Unlock()

	if !entry.mu.TryLock() {
		uc.sessionLocksMu.Lock()
		entry.refCount--
		if entry.refCount == 0 {
			delete(uc.sessionLocks, sessionID)
		}
		uc.sessionLocksMu.Unlock()
		return nil, fmt.Errorf("%w: session %q is busy", ErrSessionBusy, sessionID)
	}

	unlock := func() {
		entry.mu.Unlock()

		uc.sessionLocksMu.Lock()
		entry.refCount--
		if entry.refCount == 0 {
			delete(uc.sessionLocks, sessionID)
		}
		uc.sessionLocksMu.Unlock()
	}

	return unlock, nil
}

// workflowRun is the state of one Execute call.
type workflowRun struct {
	uc          *ExecuteAgentWorkflowUseCase
	req         ExecuteWorkflowRequest
	policy      ContextPolicy
	provider    *domain.LLMProviderConfig
	model       string
	instruction string
	settings    *domain.SecuritySettings
	tools       []domain.ToolDefinition
	history     []*domain.Message
	maxLoops    int
	seenCalls   map[string]bool // name|args of the tool calls already made in this run

	// persistCtx keeps saving turn messages after the client disconnects, so a cancelled
	// request cannot leave a tool_call: without its TOOL result.
	persistCtx context.Context
}

// Execute runs one user turn: it records the prompt, then alternates LLM calls and tool calls
// until the model answers or MaxLoops is reached. Any error is also sent to req.Stream.
func (uc *ExecuteAgentWorkflowUseCase) Execute(ctx context.Context, req ExecuteWorkflowRequest) error {
	// Validate before anything dereferences the request: a nil Agent used to panic deep in the loop.
	if req.Stream == nil {
		return fmt.Errorf("%w: stream is required", ErrInvalidWorkflowRequest)
	}

	unlock, err := uc.acquireSessionLock(req.SessionID)
	if err != nil {
		req.Stream.OnError(err)
		return err
	}
	defer unlock()

	err = uc.execute(ctx, req)
	if err != nil {
		req.Stream.OnError(err)
	}
	return err
}

func (uc *ExecuteAgentWorkflowUseCase) execute(ctx context.Context, req ExecuteWorkflowRequest) error {
	if req.Agent == nil {
		return fmt.Errorf("%w: agent is required", ErrInvalidWorkflowRequest)
	}
	// Zero Trust input guardrails on the incoming prompt and its attachments.
	if req.UserPrompt != "" {
		if err := uc.guardrail.ValidatePrompt(req.UserPrompt); err != nil {
			return err
		}
	}

	run, err := uc.startRun(ctx, req)
	if err != nil {
		return err
	}
	return run.loop(ctx)
}

func (uc *ExecuteAgentWorkflowUseCase) startRun(ctx context.Context, req ExecuteWorkflowRequest) (*workflowRun, error) {
	run := &workflowRun{
		uc:         uc,
		req:        req,
		policy:     uc.contextPolicy,
		maxLoops:   req.MaxLoops,
		seenCalls:  make(map[string]bool),
		persistCtx: context.WithoutCancel(ctx),
	}
	if req.ContextPolicy != nil {
		run.policy = *req.ContextPolicy
	}
	if run.maxLoops <= 0 {
		run.maxLoops = 10
	}

	provider, err := uc.providers.GetActiveProvider(ctx)
	if err != nil {
		return nil, err
	}
	run.provider = provider
	run.model = uc.resolveModel(ctx, provider, req.ModelOverride)

	run.history, err = uc.sessions.GetSessionMessages(ctx, req.SessionID)
	if err != nil {
		return nil, err
	}
	if req.UserPrompt != "" {
		if err := run.persist(domain.SenderUser, req.UserPrompt); err != nil {
			return nil, err
		}
	}

	run.settings = uc.loadSecuritySettings(ctx)
	run.tools = uc.offeredTools(ctx, req.Agent.AllowedTools, run.settings)
	run.instruction = uc.resolveInstruction(ctx, req, run.history)
	return run, nil
}

// resolveModel picks the model for this turn: the request override, else the provider's active
// model, else a per-provider default.
func (uc *ExecuteAgentWorkflowUseCase) resolveModel(ctx context.Context, provider *domain.LLMProviderConfig, override string) string {
	if override != "" {
		return override
	}
	if uc.models != nil {
		if models, err := uc.models.ListModels(ctx, provider.ID); err == nil {
			for _, m := range models {
				if m.IsActive {
					return m.ModelName
				}
			}
		}
	}
	switch provider.Provider {
	case domain.ProviderGemini:
		return "gemini-2.0-flash"
	case domain.ProviderOllama:
		return "llama3.1"
	default:
		return string(provider.Provider)
	}
}

// resolveInstruction picks the system instruction: the agent's, else the session's first SYSTEM
// message, else the session's prompt override.
func (uc *ExecuteAgentWorkflowUseCase) resolveInstruction(ctx context.Context, req ExecuteWorkflowRequest, history []*domain.Message) string {
	if req.Agent.SystemInstructions != "" {
		return req.Agent.SystemInstructions
	}
	for _, msg := range history {
		if msg.Sender == domain.SenderSystem {
			return msg.Content
		}
	}
	if session, err := uc.sessions.GetSession(ctx, req.SessionID); err == nil && session != nil {
		return session.SystemPromptOverride
	}
	return ""
}

func (uc *ExecuteAgentWorkflowUseCase) loadSecuritySettings(ctx context.Context) *domain.SecuritySettings {
	if uc.security == nil {
		return domain.DefaultSecuritySettings()
	}
	stored, err := uc.security.GetSecuritySettings(ctx)
	if err != nil || stored == nil {
		// Fail closed: the defaults could re-enable tools the user disabled.
		slog.Error("failed to load security settings; native file and terminal tools disabled for this turn", "err", err)
		return domain.LockedDownSecuritySettings()
	}
	return stored
}

// finalTurnNotice is appended to the system instruction on the last turn, where no tools are offered.
const finalTurnNotice = "CRITICAL: You have reached the maximum tool invocation limit. Do NOT invoke any further tools. You must synthesize and provide your final response to the user immediately based on the context and tool results gathered so far."

func (r *workflowRun) loop(ctx context.Context) error {
	for turn := 0; turn < r.maxLoops; turn++ {
		lastTurn := turn == r.maxLoops-1
		decision, llmCallID, err := r.generate(ctx, lastTurn)
		if err != nil {
			return err
		}

		switch decision.Type {
		case DecisionEmitToken:
			if err := r.req.Stream.OnToken(decision.Token); err != nil {
				return err
			}
		case DecisionInvokeTool:
			if lastTurn {
				// No tools were offered on this turn; a model that asks for one anyway does not get it.
				return r.finishAtLimit()
			}
			if err := r.invokeTool(ctx, decision, llmCallID); err != nil {
				return err
			}
		case DecisionFinalizeResponse:
			if err := r.persist(domain.SenderAgent, decision.Token); err != nil {
				// The client reloads history after the stream; an unpersisted answer would vanish.
				return fmt.Errorf("failed to persist final response: %w", err)
			}
			return r.req.Stream.OnFinalResponse(decision.Token)
		}
	}
	return r.finishAtLimit()
}

// generate asks the LLM for the next step and records the call in telemetry. When the model is
// unavailable it retries once on the provider's fallback model.
func (r *workflowRun) generate(ctx context.Context, lastTurn bool) (*LLMDecision, string, error) {
	tools, instruction := r.tools, r.instruction
	if lastTurn {
		tools = nil
		if instruction != "" {
			instruction += "\n\n"
		}
		instruction += finalTurnNotice
	}
	history := SanitizeHistoryForLLM(r.history, r.policy)

	start := time.Now()
	tokensStreamed := false
	var streamErr error
	decision, err := r.uc.llm.Generate(ctx, r.provider, r.model, instruction, history, tools, func(token string) {
		tokensStreamed = true
		if streamErr == nil {
			if sErr := r.req.Stream.OnToken(token); sErr != nil {
				streamErr = sErr
			}
		}
	})
	if streamErr != nil {
		return nil, "", streamErr
	}
	// Fall back only on a typed unavailability error and only before any token reached the
	// client: the protocol cannot retract streamed text, so a fallback would append a second
	// answer to the partial one.
	if err != nil && errors.Is(err, ErrModelUnavailable) && !tokensStreamed && canFallback(r.provider.Provider, r.model) {
		fallbackModel := getFallbackModel(r.provider.Provider, r.model)
		slog.Warn("primary model unavailable, attempting graceful fallback...",
			"primary", r.model,
			"fallback", fallbackModel,
			"err", err,
		)
		if err := r.req.Stream.OnToken(fmt.Sprintf("\n\n*(Notice: %s is currently experiencing high demand. Automatically switching to %s to complete your request.)*\n\n", r.model, fallbackModel)); err != nil {
			return nil, "", err
		}
		r.model = fallbackModel
		start = time.Now()
		decision, err = r.uc.llm.Generate(ctx, r.provider, r.model, instruction, history, tools, func(token string) {
			if streamErr == nil {
				if sErr := r.req.Stream.OnToken(token); sErr != nil {
					streamErr = sErr
				}
			}
		})
		if streamErr != nil {
			return nil, "", streamErr
		}
	}
	if err != nil {
		return nil, "", err
	}

	call := &domain.LLMCallTelemetry{
		ID:               uuid.NewString(),
		SessionID:        r.req.SessionID,
		Model:            r.model,
		PromptTokens:     decision.Usage.PromptTokens,
		CompletionTokens: decision.Usage.CompletionTokens,
		TotalTokens:      decision.Usage.TotalTokens,
		DurationMs:       time.Since(start).Milliseconds(),
		CreatedAt:        time.Now(),
	}
	if err := r.uc.telemetry.LogLLMCall(ctx, call); err != nil {
		slog.Error("Error logging LLM call", "err", err)
	}
	return decision, call.ID, nil
}

// invokeTool runs one tool call and records it as the tool_call:/TOOL message pair.
func (r *workflowRun) invokeTool(ctx context.Context, decision *LLMDecision, llmCallID string) error {
	// Normalize arguments first, so the persisted tool_call: is always valid JSON (an empty
	// RawMessage made json.Marshal fail and the message became a bare "tool_call:").
	args, argsErr := normalizeToolArgs(decision.ToolArgs)
	if err := r.req.Stream.OnToolStart(decision.ToolName, args); err != nil {
		return err
	}

	callContent, err := domain.FormatToolCallContent(domain.ToolCallPayload{
		Name:             decision.ToolName,
		Args:             json.RawMessage(args),
		ThoughtSignature: decision.ThoughtSignature,
	})
	if err != nil {
		return fmt.Errorf("failed to format tool call message: %w", err)
	}
	if err := r.persist(domain.SenderAgent, callContent); err != nil {
		// Running the tool without its recorded call would break the tool_call/TOOL sequence.
		return fmt.Errorf("failed to persist tool call: %w", err)
	}

	start := time.Now()
	outcome := r.dispatch(ctx, decision.ToolName, args, argsErr)
	duration := time.Since(start).Milliseconds()
	if err := r.req.Stream.OnToolComplete(decision.ToolName, outcome.content, outcome.status, duration); err != nil {
		return err
	}

	if err := r.uc.telemetry.LogToolCall(ctx, &domain.ToolCallTelemetry{
		ID:         uuid.NewString(),
		SessionID:  r.req.SessionID,
		LLMCallID:  llmCallID,
		ToolName:   decision.ToolName,
		Arguments:  args,
		Status:     telemetryStatus(outcome.status),
		DurationMs: duration,
		CreatedAt:  time.Now(),
	}); err != nil {
		slog.Error("Error logging tool call", "err", err)
	}

	if err := r.persist(domain.SenderTool, outcome.content); err != nil {
		return fmt.Errorf("failed to persist tool result: %w", err)
	}
	return r.pace(ctx, duration)
}

// telemetryStatus maps a tool outcome onto the statuses tool_telemetry accepts: its CHECK
// constraint (Schema v3) has no REJECTED, so a user denial is recorded as a FAILURE. The client
// still receives REJECTED on the stream.
func telemetryStatus(s domain.ToolCallStatus) domain.ToolCallStatus {
	if s == domain.StatusRejected {
		return domain.StatusFailure
	}
	return s
}

// pace keeps a minimum interval between tool turns, so sub-millisecond local tools do not fire
// LLM calls in a burst. A policy value of 0 means the default; -1 disables pacing.
func (r *workflowRun) pace(ctx context.Context, toolDurationMs int64) error {
	floor := r.policy.MinToolPacingDurationMs
	if floor == 0 {
		floor = DefaultContextPolicy().MinToolPacingDurationMs
	}
	if floor <= 0 || toolDurationMs >= int64(floor) {
		return nil
	}
	select {
	case <-ctx.Done():
		return ctx.Err()
	case <-time.After(time.Duration(int64(floor)-toolDurationMs) * time.Millisecond):
		return nil
	}
}

// finishAtLimit answers when the loop budget is spent, keeping any partial text the agent
// produced during this turn.
func (r *workflowRun) finishAtLimit() error {
	// The search stops at the turn's user message: it used to walk the whole history and quote
	// the previous turn's final answer.
	var partialText string
	for i := len(r.history) - 1; i >= 0 && r.history[i].Sender != domain.SenderUser; i-- {
		if m := r.history[i]; m.Sender == domain.SenderAgent && !strings.HasPrefix(m.Content, toolCallPrefix) {
			partialText = m.Content
			break
		}
	}

	response := fmt.Sprintf(
		"I've reached the maximum number of steps (%d) allowed for a single request. Try breaking this into a smaller, more focused task.",
		r.maxLoops,
	)
	if partialText != "" {
		response = partialText + "\n\n*(Note: " + response + ")*"
	}
	if err := r.persist(domain.SenderAgent, response); err != nil {
		return err
	}
	return r.req.Stream.OnFinalResponse(response)
}

// persist saves a message of this run and appends it to the history sent to the LLM.
func (r *workflowRun) persist(sender domain.MessageSender, content string) error {
	msg := &domain.Message{
		ID:        uuid.NewString(),
		SessionID: r.req.SessionID,
		Sender:    sender,
		Content:   content,
		CreatedAt: time.Now(),
	}
	if err := r.uc.sessions.SaveMessage(r.persistCtx, msg); err != nil {
		return err
	}
	r.history = append(r.history, msg)
	return nil
}

func canFallback(prov domain.LLMProvider, currentModel string) bool {
	if prov == domain.ProviderGemini {
		return currentModel != "gemini-2.0-flash" && currentModel != "gemini-1.5-flash"
	}
	return false
}

func getFallbackModel(prov domain.LLMProvider, currentModel string) string {
	if prov == domain.ProviderGemini {
		return "gemini-2.0-flash"
	}
	return currentModel
}
