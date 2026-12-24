// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase

import (
	"context"
	"errors"

	"github.com/devherik/jun/harness/core/domain"
)

// MessageRepository persists and retrieves immutable conversation messages.
type MessageRepository interface {
	SaveMessage(ctx context.Context, message *domain.Message) error
	GetSessionMessages(ctx context.Context, sessionID string) ([]*domain.Message, error)
}

// SessionReader retrieves session metadata.
type SessionReader interface {
	GetSession(ctx context.Context, id string) (*domain.ChatSession, error)
}

// SessionWriter manages session lifecycle operations.
type SessionWriter interface {
	CreateSession(ctx context.Context, session *domain.ChatSession) error
	ListSessions(ctx context.Context) ([]*domain.ChatSession, error)
	DeleteSession(ctx context.Context, id string) error
	UpdateSessionTitle(ctx context.Context, id string, title string) error
}

// SessionRepository is the composite interface for full session and message persistence.
type SessionRepository interface {
	SessionReader
	SessionWriter
	MessageRepository
}

// WorkflowSessionStore defines the exact session and message contracts required by the workflow engine.
type WorkflowSessionStore interface {
	SessionReader
	MessageRepository
}

// ActiveProviderReader retrieves the currently active LLM provider configuration.
type ActiveProviderReader interface {
	GetActiveProvider(ctx context.Context) (*domain.LLMProviderConfig, error)
}

// LLMProviderRepository defines the interface for managing LLM configurations and API credentials.
type LLMProviderRepository interface {
	ActiveProviderReader
	SaveProvider(ctx context.Context, provider *domain.LLMProviderConfig) error
	GetProvider(ctx context.Context, id string) (*domain.LLMProviderConfig, error)
	ListProviders(ctx context.Context) ([]*domain.LLMProviderConfig, error)
	DeleteProvider(ctx context.Context, id string) error
}

// ModelLister retrieves available models for a given provider.
type ModelLister interface {
	ListModels(ctx context.Context, providerID string) ([]*domain.LLMModel, error)
}

// LLMModelRepository defines the interface for persisting and managing available models per provider.
type LLMModelRepository interface {
	ModelLister
	SaveModel(ctx context.Context, model *domain.LLMModel) error
	GetModel(ctx context.Context, id string) (*domain.LLMModel, error)
	ListActiveModels(ctx context.Context) ([]*domain.LLMModel, error)
	DeleteModel(ctx context.Context, id string) error
	SetModelActive(ctx context.Context, id string, isActive bool) error
}

// SecretEncryptor defines the cryptographic contract for securing sensitive secrets at rest.
//
// aad (additional authenticated data) binds a ciphertext to the record it belongs to, e.g.
// "llm_provider:<id>": decrypting with any other aad fails, so a ciphertext copied into another
// row is rejected instead of being accepted as that row's secret. It is not secret and not stored.
type SecretEncryptor interface {
	Encrypt(plainText, aad string) (string, error)
	// Decrypt returns an error wrapping ErrSecretNotEncrypted when the value is not in the
	// encrypted format at all (e.g. a key stored in plaintext before encryption existed), as
	// opposed to a well-formed ciphertext that fails to decrypt (e.g. the master key changed or
	// the aad does not match).
	Decrypt(cipherText, aad string) (string, error)
}

// ErrModelUnavailable is wrapped by LLMClient implementations when the model is temporarily unable
// to serve the request (overloaded, rate limited), i.e. when retrying on another model may help.
var ErrModelUnavailable = errors.New("model temporarily unavailable")

// ErrStreamTimeout is wrapped by LLMClient implementations when a streaming response stalls with
// no data received for longer than the inactivity timeout threshold.
var ErrStreamTimeout = errors.New("llm stream inactivity timeout")

// ErrSecretNotEncrypted marks a value that was never produced by SecretEncryptor.Encrypt.
var ErrSecretNotEncrypted = errors.New("value is not an encrypted secret")

// MCPServerRepository defines the interface for managing configured external MCP servers.
type MCPServerRepository interface {
	SaveServer(ctx context.Context, server *domain.MCPServer) error
	GetServer(ctx context.Context, name string) (*domain.MCPServer, error)
	ListServers(ctx context.Context) ([]*domain.MCPServer, error)
	DeleteServer(ctx context.Context, name string) error
}

// ToolApprovalWriter records pending or updated approval records.
type ToolApprovalWriter interface {
	SaveApproval(ctx context.Context, approval *domain.ToolApproval) error
}

// ToolApprovalReader retrieves approvals by ID.
type ToolApprovalReader interface {
	GetApproval(ctx context.Context, id string) (*domain.ToolApproval, error)
}

// ToolApprovalRepository defines the composite interface for persisting and retrieving user approval decisions.
type ToolApprovalRepository interface {
	ToolApprovalWriter
	ToolApprovalReader
}

// ToolApprovalGate parks a workflow until the user resolves a tool approval.
//
// Register must be called before the approval request reaches the client, so a verdict that
// arrives immediately is never lost. Wait blocks until the verdict arrives or ctx is done, and
// always releases the registration before returning.
type ToolApprovalGate interface {
	Register(approvalID string)
	Wait(ctx context.Context, approvalID string) (bool, error)
}

// SecuritySettingsReader retrieves security and sandbox settings.
type SecuritySettingsReader interface {
	GetSecuritySettings(ctx context.Context) (*domain.SecuritySettings, error)
}

// SecuritySettingsWriter updates security and sandbox settings.
type SecuritySettingsWriter interface {
	SaveSecuritySettings(ctx context.Context, settings *domain.SecuritySettings) error
}

// SafeCommandReader retrieves allowlisted commands.
type SafeCommandReader interface {
	ListSafeCommands(ctx context.Context) ([]*domain.SafeCommand, error)
}

// SafeCommandWriter manages safe command allowlist records.
type SafeCommandWriter interface {
	AddSafeCommand(ctx context.Context, pattern string) (*domain.SafeCommand, error)
	DeleteSafeCommand(ctx context.Context, id string) error
}

// SecurityRepository defines the composite persistence contract for sandbox settings and safe commands.
type SecurityRepository interface {
	SecuritySettingsReader
	SecuritySettingsWriter
	SafeCommandReader
	SafeCommandWriter
}

// StandardToolExecutor controls execution of standard built-in filesystem and terminal tools.
type StandardToolExecutor interface {
	ReadFile(ctx context.Context, path string, settings *domain.SecuritySettings) (string, error)
	WriteFile(ctx context.Context, path string, content string, settings *domain.SecuritySettings) error
	ListDirectory(ctx context.Context, path string, settings *domain.SecuritySettings) ([]domain.DirectoryEntry, error)
	RunCommand(ctx context.Context, command string, cwd string, settings *domain.SecuritySettings) (string, error)
}

// TelemetryRecorder logs LLM and tool invocation audit data.
type TelemetryRecorder interface {
	LogLLMCall(ctx context.Context, log *domain.LLMCallTelemetry) error
	LogToolCall(ctx context.Context, log *domain.ToolCallTelemetry) error
}

// TelemetryReader retrieves telemetry records for audit and dashboarding.
type TelemetryReader interface {
	GetLLMCalls(ctx context.Context, sessionID string) ([]*domain.LLMCallTelemetry, error)
	GetToolCalls(ctx context.Context, sessionID string) ([]*domain.ToolCallTelemetry, error)
	GetToolCallsByLLMCall(ctx context.Context, llmCallID string) ([]*domain.ToolCallTelemetry, error)
}

// TelemetryRepository defines the composite interface for storing and querying LLM and tool invocation audit data.
type TelemetryRepository interface {
	TelemetryRecorder
	TelemetryReader
}

// ConfigurationLoader defines the interface to load configuration from the physical repository (e.g. config.json).
type ConfigurationLoader interface {
	LoadConfig(ctx context.Context) ([]*domain.MCPServer, []*domain.LLMProviderConfig, error)
}

// ConfigurationWriter defines the interface to persist configuration to the physical repository (e.g. config.json).
type ConfigurationWriter interface {
	SaveConfig(ctx context.Context, servers []*domain.MCPServer, providers []*domain.LLMProviderConfig) error
}

// MCPToolCatalog lists and resolves the tools exposed by running MCP servers.
type MCPToolCatalog interface {
	GetRunningServers(ctx context.Context) ([]string, error)
	GetServerTools(ctx context.Context, serverName string) ([]domain.ToolDefinition, error)
	ListActiveTools(ctx context.Context) ([]domain.ToolDefinition, error)
	ResolveTool(ctx context.Context, name string) (serverName, rawToolName string, ok bool)
}

// MCPServerManager defines the interface for managing active stdio/SSE process lifetimes and tool discovery.
type MCPServerManager interface {
	MCPToolCatalog
	StartServer(ctx context.Context, server *domain.MCPServer) error
	StopServer(ctx context.Context, name string) error
}

type LLMDecisionType string

const (
	DecisionEmitToken        LLMDecisionType = "EMIT_TOKEN"
	DecisionInvokeTool       LLMDecisionType = "INVOKE_TOOL"
	DecisionFinalizeResponse LLMDecisionType = "FINALIZE_RESPONSE"
)

type LLMUsage struct {
	PromptTokens     int
	CompletionTokens int
	TotalTokens      int
}

type LLMDecision struct {
	Type             LLMDecisionType
	Token            string // Used for EMIT_TOKEN and FINALIZE_RESPONSE
	ToolName         string // Used for INVOKE_TOOL
	ToolArgs         string // Used for INVOKE_TOOL (JSON argument string)
	ThoughtSignature string // Used for INVOKE_TOOL (opaque thought signature from thinking models)
	Usage            LLMUsage
}

// TokenStreamFunc is called incrementally as tokens are streamed from the LLM provider.
type TokenStreamFunc func(token string)

// LLMClient abstracts generating responses and decisions from an LLM.
type LLMClient interface {
	Generate(ctx context.Context, provider *domain.LLMProviderConfig, modelName string, systemInstruction string, history []*domain.Message, tools []domain.ToolDefinition, onToken TokenStreamFunc) (*LLMDecision, error)
}

type MCPResult struct {
	Content string
	IsError bool
}

// MCPServerExecutor controls the invocation/execution of tools against active MCP servers.
type MCPServerExecutor interface {
	ExecuteTool(ctx context.Context, serverName string, toolName string, arguments string) (*MCPResult, error)
}

// WorkflowEventStream defines standard callbacks to stream real-time execution steps back to the UI.
// Methods return an error when stream transmission fails (e.g. client disconnects), allowing
// the workflow interactor to abort promptly.
type WorkflowEventStream interface {
	OnToken(token string) error
	OnToolStart(toolName string, args string) error
	// OnToolComplete reports a finished tool call. status is the call's outcome, including
	// domain.StatusRejected when the user denied it at the approval gate.
	OnToolComplete(toolName, result string, status domain.ToolCallStatus, durationMs int64) error
	OnFinalResponse(content string) error
	OnToolApprovalRequired(approvalID string, mcpServerName string, toolName string, args string) error
	OnError(err error)
}
