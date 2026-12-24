// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"strings"
	"sync"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

type MockConfigurationLoader struct {
	mu           sync.Mutex
	MCPServers   []*domain.MCPServer
	LLMProviders []*domain.LLMProviderConfig
	ErrToReturn  error
}

func (m *MockConfigurationLoader) LoadConfig(ctx context.Context) ([]*domain.MCPServer, []*domain.LLMProviderConfig, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, nil, m.ErrToReturn
	}
	return m.MCPServers, m.LLMProviders, nil
}

type MockConfigurationWriter struct {
	mu             sync.Mutex
	SavedServers   []*domain.MCPServer
	SavedProviders []*domain.LLMProviderConfig
	SaveCallCount  int
	ErrToReturn    error
}

func NewMockConfigurationWriter() *MockConfigurationWriter {
	return &MockConfigurationWriter{}
}

func (m *MockConfigurationWriter) SaveConfig(ctx context.Context, servers []*domain.MCPServer, providers []*domain.LLMProviderConfig) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	m.SavedServers = servers
	m.SavedProviders = providers
	m.SaveCallCount++
	return nil
}

type MockMCPServerManager struct {
	mu             sync.Mutex
	StartedServers map[string]*domain.MCPServer
	StoppedServers []string
	ServerTools    map[string][]domain.ToolDefinition
	ErrToReturn    error
}

func NewMockMCPServerManager() *MockMCPServerManager {
	return &MockMCPServerManager{
		StartedServers: make(map[string]*domain.MCPServer),
		ServerTools:    make(map[string][]domain.ToolDefinition),
	}
}

func (m *MockMCPServerManager) StartServer(ctx context.Context, server *domain.MCPServer) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	m.StartedServers[server.Name] = server
	return nil
}

func (m *MockMCPServerManager) StopServer(ctx context.Context, name string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	delete(m.StartedServers, name)
	m.StoppedServers = append(m.StoppedServers, name)
	return nil
}

func (m *MockMCPServerManager) GetRunningServers(ctx context.Context) ([]string, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	var running []string
	for k := range m.StartedServers {
		running = append(running, k)
	}
	return running, nil
}

func (m *MockMCPServerManager) GetServerTools(ctx context.Context, serverName string) ([]domain.ToolDefinition, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	return m.ServerTools[serverName], nil
}

func (m *MockMCPServerManager) ListActiveTools(ctx context.Context) ([]domain.ToolDefinition, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	counts := make(map[string]int)
	for serverName := range m.StartedServers {
		for _, t := range m.ServerTools[serverName] {
			counts[t.Name]++
		}
	}
	var all []domain.ToolDefinition
	for serverName := range m.StartedServers {
		for _, t := range m.ServerTools[serverName] {
			if counts[t.Name] > 1 {
				t.Name = domain.NamespaceToolName(serverName, t.Name)
			}
			all = append(all, t)
		}
	}
	return all, nil
}

func (m *MockMCPServerManager) ResolveTool(ctx context.Context, name string) (string, string, bool) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return "", "", false
	}
	for serverName := range m.StartedServers {
		prefix := serverName + domain.MCPToolNamespaceSep
		if strings.HasPrefix(name, prefix) {
			raw := strings.TrimPrefix(name, prefix)
			for _, t := range m.ServerTools[serverName] {
				if t.Name == raw {
					return serverName, raw, true
				}
			}
		}
	}
	var matchedServer string
	var matches int
	for serverName := range m.StartedServers {
		for _, t := range m.ServerTools[serverName] {
			if t.Name == name {
				matchedServer = serverName
				matches++
			}
		}
	}
	if matches == 1 {
		return matchedServer, name, true
	}
	return "", "", false
}

type MockMCPServerRepository struct {
	mu          sync.Mutex
	Servers     map[string]*domain.MCPServer
	ErrToReturn error
}

func NewMockMCPServerRepository() *MockMCPServerRepository {
	return &MockMCPServerRepository{
		Servers: make(map[string]*domain.MCPServer),
	}
}

func (m *MockMCPServerRepository) SaveServer(ctx context.Context, server *domain.MCPServer) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	m.Servers[server.Name] = server
	return nil
}

func (m *MockMCPServerRepository) GetServer(ctx context.Context, name string) (*domain.MCPServer, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	s, ok := m.Servers[name]
	if !ok {
		return nil, domain.ErrMcpServerNotFound
	}
	return s, nil
}

func (m *MockMCPServerRepository) ListServers(ctx context.Context) ([]*domain.MCPServer, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	var list []*domain.MCPServer
	for _, s := range m.Servers {
		list = append(list, s)
	}
	return list, nil
}

func (m *MockMCPServerRepository) DeleteServer(ctx context.Context, name string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	delete(m.Servers, name)
	return nil
}

type MockLLMProviderRepository struct {
	mu          sync.Mutex
	Providers   map[string]*domain.LLMProviderConfig
	ErrToReturn error
}

func NewMockLLMProviderRepository() *MockLLMProviderRepository {
	return &MockLLMProviderRepository{
		Providers: make(map[string]*domain.LLMProviderConfig),
	}
}

func (m *MockLLMProviderRepository) SaveProvider(ctx context.Context, provider *domain.LLMProviderConfig) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	m.Providers[provider.ID] = provider
	return nil
}

func (m *MockLLMProviderRepository) GetProvider(ctx context.Context, id string) (*domain.LLMProviderConfig, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	p, ok := m.Providers[id]
	if !ok {
		return nil, errors.New("provider not found")
	}
	return p, nil
}

func (m *MockLLMProviderRepository) GetActiveProvider(ctx context.Context) (*domain.LLMProviderConfig, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	for _, p := range m.Providers {
		if p.IsActive {
			return p, nil
		}
	}
	return nil, errors.New("no active provider")
}

func (m *MockLLMProviderRepository) ListProviders(ctx context.Context) ([]*domain.LLMProviderConfig, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	var list []*domain.LLMProviderConfig
	for _, p := range m.Providers {
		list = append(list, p)
	}
	return list, nil
}

func (m *MockLLMProviderRepository) DeleteProvider(ctx context.Context, id string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	delete(m.Providers, id)
	return nil
}

type MockLLMClient struct {
	mu            sync.Mutex
	Decisions     []*usecase.LLMDecision
	CallCount     int
	Err           error
	ReceivedTools []domain.ToolDefinition
	GenerateFunc  func(ctx context.Context, provider *domain.LLMProviderConfig, modelName string, systemInstruction string, history []*domain.Message, tools []domain.ToolDefinition, onToken usecase.TokenStreamFunc) (*usecase.LLMDecision, error)
}

func (m *MockLLMClient) Generate(ctx context.Context, provider *domain.LLMProviderConfig, modelName string, systemInstruction string, history []*domain.Message, tools []domain.ToolDefinition, onToken usecase.TokenStreamFunc) (*usecase.LLMDecision, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.ReceivedTools = tools
	if m.GenerateFunc != nil {
		return m.GenerateFunc(ctx, provider, modelName, systemInstruction, history, tools, onToken)
	}
	if m.Err != nil {
		return nil, m.Err
	}
	if m.CallCount >= len(m.Decisions) {
		res := &usecase.LLMDecision{
			Type:  usecase.DecisionFinalizeResponse,
			Token: "Default final response",
		}
		if onToken != nil {
			onToken(res.Token)
		}
		return res, nil
	}
	dec := m.Decisions[m.CallCount]
	m.CallCount++
	if onToken != nil && dec.Type == usecase.DecisionFinalizeResponse && dec.Token != "" {
		onToken(dec.Token)
	}
	return dec, nil
}

type MockLLMModelRepository struct {
	mu     sync.Mutex
	Models map[string]*domain.LLMModel
}

func NewMockLLMModelRepository() *MockLLMModelRepository {
	return &MockLLMModelRepository{
		Models: make(map[string]*domain.LLMModel),
	}
}

func (m *MockLLMModelRepository) SaveModel(ctx context.Context, model *domain.LLMModel) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.Models[model.ID] = model
	return nil
}

func (m *MockLLMModelRepository) GetModel(ctx context.Context, id string) (*domain.LLMModel, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	model, ok := m.Models[id]
	if !ok {
		return nil, errors.New("model not found")
	}
	return model, nil
}

func (m *MockLLMModelRepository) ListModels(ctx context.Context, providerID string) ([]*domain.LLMModel, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var res []*domain.LLMModel
	for _, model := range m.Models {
		if providerID == "" || model.ProviderID == providerID {
			res = append(res, model)
		}
	}
	return res, nil
}

func (m *MockLLMModelRepository) ListActiveModels(ctx context.Context) ([]*domain.LLMModel, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var res []*domain.LLMModel
	for _, model := range m.Models {
		if model.IsActive {
			res = append(res, model)
		}
	}
	return res, nil
}

func (m *MockLLMModelRepository) DeleteModel(ctx context.Context, id string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.Models, id)
	return nil
}

func (m *MockLLMModelRepository) SetModelActive(ctx context.Context, id string, isActive bool) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	model, ok := m.Models[id]
	if !ok {
		return errors.New("model not found")
	}
	model.IsActive = isActive
	return nil
}

type MockMCPServerExecutor struct {
	mu            sync.Mutex
	Results       map[string]*usecase.MCPResult // keyed by toolName
	ExecutedTools []string
	Err           error
}

func NewMockMCPServerExecutor() *MockMCPServerExecutor {
	return &MockMCPServerExecutor{
		Results: make(map[string]*usecase.MCPResult),
	}
}

func (m *MockMCPServerExecutor) ExecuteTool(ctx context.Context, serverName string, toolName string, arguments string) (*usecase.MCPResult, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.Err != nil {
		return nil, m.Err
	}
	m.ExecutedTools = append(m.ExecutedTools, toolName)
	res, ok := m.Results[toolName]
	if !ok {
		return &usecase.MCPResult{Content: "default tool result", IsError: false}, nil
	}
	return res, nil
}

type MockWorkflowEventStream struct {
	mu                   sync.Mutex
	Tokens               []string
	ToolStarts           []string
	ToolCompletes        []string
	ToolCompleteStatuses []domain.ToolCallStatus
	FinalResponse        string
	ErrReceived          error
	ErrToReturn          error
	ApprovalRequiredTool string
	ApprovalRequiredArgs string
}

func (m *MockWorkflowEventStream) OnToken(token string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.Tokens = append(m.Tokens, token)
	return m.ErrToReturn
}

func (m *MockWorkflowEventStream) OnToolStart(toolName string, args string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.ToolStarts = append(m.ToolStarts, toolName)
	return m.ErrToReturn
}

func (m *MockWorkflowEventStream) OnToolComplete(toolName, result string, status domain.ToolCallStatus, durationMs int64) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.ToolCompletes = append(m.ToolCompletes, toolName)
	m.ToolCompleteStatuses = append(m.ToolCompleteStatuses, status)
	return m.ErrToReturn
}

func (m *MockWorkflowEventStream) OnFinalResponse(content string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.FinalResponse = content
	return m.ErrToReturn
}

func (m *MockWorkflowEventStream) OnError(err error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.ErrReceived = err
}

func (m *MockWorkflowEventStream) OnToolApprovalRequired(approvalID string, mcpServerName string, toolName string, args string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.ApprovalRequiredTool = toolName
	m.ApprovalRequiredArgs = args
	return m.ErrToReturn
}

type MockToolApprovalRepository struct {
	mu          sync.Mutex
	Approvals   map[string]*domain.ToolApproval
	ErrToReturn error
}

func (m *MockToolApprovalRepository) SaveApproval(ctx context.Context, approval *domain.ToolApproval) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	if m.Approvals == nil {
		m.Approvals = make(map[string]*domain.ToolApproval)
	}
	m.Approvals[approval.ID] = approval
	return nil
}

func (m *MockToolApprovalRepository) GetApproval(ctx context.Context, id string) (*domain.ToolApproval, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	if m.Approvals == nil {
		return nil, errors.New("approval not found")
	}
	app, ok := m.Approvals[id]
	if !ok {
		return nil, errors.New("approval not found")
	}
	return app, nil
}

type MockToolApprovalGate struct {
	mu         sync.Mutex
	Approved   bool
	WaitErr    error // simulates an expired or cancelled wait
	registered map[string]bool
	WaitCalls  []string
}

func (m *MockToolApprovalGate) Register(approvalID string) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.registered == nil {
		m.registered = make(map[string]bool)
	}
	m.registered[approvalID] = true
}

// Wait mirrors the real registry contract: waiting on an approval that was never registered fails.
func (m *MockToolApprovalGate) Wait(ctx context.Context, approvalID string) (bool, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.WaitCalls = append(m.WaitCalls, approvalID)
	if !m.registered[approvalID] {
		return false, errors.New("approval waited on before being registered")
	}
	delete(m.registered, approvalID)
	if m.WaitErr != nil {
		return false, m.WaitErr
	}
	return m.Approved, nil
}

type MockTelemetryRepository struct {
	mu          sync.Mutex
	LLMCalls    []*domain.LLMCallTelemetry
	ToolCalls   []*domain.ToolCallTelemetry
	ErrToReturn error
}

func NewMockTelemetryRepository() *MockTelemetryRepository {
	return &MockTelemetryRepository{}
}

func (m *MockTelemetryRepository) LogLLMCall(ctx context.Context, log *domain.LLMCallTelemetry) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	m.LLMCalls = append(m.LLMCalls, log)
	return nil
}

func (m *MockTelemetryRepository) LogToolCall(ctx context.Context, log *domain.ToolCallTelemetry) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	m.ToolCalls = append(m.ToolCalls, log)
	return nil
}

func (m *MockTelemetryRepository) GetLLMCalls(ctx context.Context, sessionID string) ([]*domain.LLMCallTelemetry, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var res []*domain.LLMCallTelemetry
	for _, c := range m.LLMCalls {
		if c.SessionID == sessionID {
			res = append(res, c)
		}
	}
	return res, nil
}

func (m *MockTelemetryRepository) GetToolCalls(ctx context.Context, sessionID string) ([]*domain.ToolCallTelemetry, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var res []*domain.ToolCallTelemetry
	for _, t := range m.ToolCalls {
		if t.SessionID == sessionID {
			res = append(res, t)
		}
	}
	return res, nil
}

func (m *MockTelemetryRepository) GetToolCallsByLLMCall(ctx context.Context, llmCallID string) ([]*domain.ToolCallTelemetry, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var res []*domain.ToolCallTelemetry
	for _, t := range m.ToolCalls {
		if t.LLMCallID == llmCallID {
			res = append(res, t)
		}
	}
	return res, nil
}

type MockRAGRepository struct {
	mu            sync.Mutex
	Chunks        []*domain.DocumentChunk
	SearchResults []domain.DocumentChunkResult
	ErrToReturn   error
}

func NewMockRAGRepository() *MockRAGRepository {
	return &MockRAGRepository{}
}

func (m *MockRAGRepository) IndexDocument(ctx context.Context, docName string, chunks []string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	for i, c := range chunks {
		m.Chunks = append(m.Chunks, &domain.DocumentChunk{
			ID:           int64(len(m.Chunks) + 1),
			DocumentName: docName,
			ChunkIndex:   i,
			Content:      c,
		})
	}
	return nil
}

func (m *MockRAGRepository) Search(ctx context.Context, query string, limit int) ([]domain.DocumentChunkResult, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	if len(m.SearchResults) > 0 {
		return m.SearchResults, nil
	}
	var results []domain.DocumentChunkResult
	for _, c := range m.Chunks {
		results = append(results, domain.DocumentChunkResult{
			Chunk: c,
			Score: 1.0,
		})
		if len(results) >= limit {
			break
		}
	}
	return results, nil
}

func (m *MockRAGRepository) DeleteDocument(ctx context.Context, docName string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	var remaining []*domain.DocumentChunk
	for _, c := range m.Chunks {
		if c.DocumentName != docName {
			remaining = append(remaining, c)
		}
	}
	m.Chunks = remaining
	return nil
}

func (m *MockRAGRepository) Clear(ctx context.Context) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	m.Chunks = nil
	return nil
}

func (m *MockRAGRepository) ListDocuments(ctx context.Context) ([]domain.IndexedDocument, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	counts := make(map[string]int)
	var order []string
	for _, c := range m.Chunks {
		if counts[c.DocumentName] == 0 {
			order = append(order, c.DocumentName)
		}
		counts[c.DocumentName]++
	}
	var res []domain.IndexedDocument
	for _, name := range order {
		res = append(res, domain.IndexedDocument{
			Name:       name,
			ChunkCount: counts[name],
			CreatedAt:  time.Now(),
		})
	}
	return res, nil
}

type MockSecurityRepository struct {
	mu           sync.Mutex
	Settings     *domain.SecuritySettings
	SafeCommands []*domain.SafeCommand
	ErrToReturn  error
}

func NewMockSecurityRepository() *MockSecurityRepository {
	return &MockSecurityRepository{
		Settings: domain.DefaultSecuritySettings(),
	}
}

func (m *MockSecurityRepository) GetSecuritySettings(ctx context.Context) (*domain.SecuritySettings, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	return m.Settings, nil
}

func (m *MockSecurityRepository) SaveSecuritySettings(ctx context.Context, settings *domain.SecuritySettings) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	m.Settings = settings
	return nil
}

func (m *MockSecurityRepository) ListSafeCommands(ctx context.Context) ([]*domain.SafeCommand, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	return m.SafeCommands, nil
}

func (m *MockSecurityRepository) AddSafeCommand(ctx context.Context, pattern string) (*domain.SafeCommand, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return nil, m.ErrToReturn
	}
	cmd := &domain.SafeCommand{
		ID:        "mock-id",
		Pattern:   pattern,
		CreatedAt: time.Now(),
	}
	m.SafeCommands = append(m.SafeCommands, cmd)
	return cmd, nil
}

func (m *MockSecurityRepository) DeleteSafeCommand(ctx context.Context, id string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ErrToReturn != nil {
		return m.ErrToReturn
	}
	var rem []*domain.SafeCommand
	for _, c := range m.SafeCommands {
		if c.ID != id {
			rem = append(rem, c)
		}
	}
	m.SafeCommands = rem
	return nil
}

type MockStandardToolExecutor struct {
	mu           sync.Mutex
	ReadFileFn   func(ctx context.Context, path string, settings *domain.SecuritySettings) (string, error)
	WriteFileFn  func(ctx context.Context, path string, content string, settings *domain.SecuritySettings) error
	ListDirFn    func(ctx context.Context, path string, settings *domain.SecuritySettings) ([]domain.DirectoryEntry, error)
	RunCommandFn func(ctx context.Context, command string, cwd string, settings *domain.SecuritySettings) (string, error)
}

func (m *MockStandardToolExecutor) ReadFile(ctx context.Context, path string, settings *domain.SecuritySettings) (string, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ReadFileFn != nil {
		return m.ReadFileFn(ctx, path, settings)
	}
	return "mock file content", nil
}

func (m *MockStandardToolExecutor) WriteFile(ctx context.Context, path string, content string, settings *domain.SecuritySettings) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.WriteFileFn != nil {
		return m.WriteFileFn(ctx, path, content, settings)
	}
	return nil
}

func (m *MockStandardToolExecutor) ListDirectory(ctx context.Context, path string, settings *domain.SecuritySettings) ([]domain.DirectoryEntry, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.ListDirFn != nil {
		return m.ListDirFn(ctx, path, settings)
	}
	return []domain.DirectoryEntry{{Name: "test.txt", IsDir: false, Size: 12}}, nil
}

func (m *MockStandardToolExecutor) RunCommand(ctx context.Context, command string, cwd string, settings *domain.SecuritySettings) (string, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.RunCommandFn != nil {
		return m.RunCommandFn(ctx, command, cwd, settings)
	}
	return "mock command output", nil
}
