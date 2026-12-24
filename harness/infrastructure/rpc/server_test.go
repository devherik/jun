// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc_test

import (
	"context"
	"errors"
	"io"
	"net"
	"sync"
	"testing"
	"time"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
	"github.com/devherik/jun-harness/infrastructure/rpc"
	"github.com/devherik/jun-harness/infrastructure/rpc/pb"

	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/credentials/insecure"
	"google.golang.org/grpc/status"
)

func TestGrpcServer_UnaryCRUD(t *testing.T) {
	sessionRepo := &mockSessionRepo{
		sessions: make(map[string]*domain.ChatSession),
	}
	providerRepo := &mockProviderRepo{}

	archiveUseCase := usecase.NewArchiveChatSessionUseCase(sessionRepo, nil, nil, nil)

	lis, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("failed to listen: %v", err)
	}
	defer lis.Close()

	grpcServer := grpc.NewServer()
	srv := rpc.NewServer(sessionRepo, providerRepo, nil, nil, nil, nil, nil, nil, nil, archiveUseCase, nil, nil)
	pb.RegisterDaemonServiceServer(grpcServer, srv)

	go func() {
		_ = grpcServer.Serve(lis)
	}()
	defer grpcServer.GracefulStop()

	conn, err := grpc.NewClient(lis.Addr().String(), grpc.WithTransportCredentials(insecure.NewCredentials()))
	if err != nil {
		t.Fatalf("failed to dial: %v", err)
	}
	defer conn.Close()

	client := pb.NewDaemonServiceClient(conn)
	ctx := context.Background()

	// 1. CreateSession test
	createResp, err := client.CreateSession(ctx, &pb.CreateSessionRequest{
		Title:                "Workflow session",
		SystemPromptOverride: "Override prompt text",
	})
	if err != nil {
		t.Fatalf("failed to create session: %v", err)
	}
	if createResp.Session.Title != "Workflow session" || createResp.Session.SystemPromptOverride != "Override prompt text" {
		t.Errorf("unexpected created session properties: %+v", createResp.Session)
	}

	msgsResp, err := client.GetSessionMessages(ctx, &pb.GetSessionMessagesRequest{SessionId: createResp.Session.Id})
	if err != nil {
		t.Fatalf("failed to get session messages: %v", err)
	}
	if len(msgsResp.Messages) != 1 || msgsResp.Messages[0].Sender != "SYSTEM" || msgsResp.Messages[0].Content != "Override prompt text" {
		t.Errorf("expected 1 SYSTEM message with override text, got: %+v", msgsResp.Messages)
	}

	// 2. GetSession test
	getResp, err := client.GetSession(ctx, &pb.GetSessionRequest{Id: createResp.Session.Id})
	if err != nil {
		t.Fatalf("failed to get session: %v", err)
	}
	if getResp.Session.Id != createResp.Session.Id {
		t.Errorf("expected session ID %s, got %s", createResp.Session.Id, getResp.Session.Id)
	}

	// 3. UpdateSessionTitle test
	_, err = client.UpdateSessionTitle(ctx, &pb.UpdateSessionTitleRequest{
		SessionId: createResp.Session.Id,
		Title:     "Renamed workflow session",
	})
	if err != nil {
		t.Fatalf("failed to update session title: %v", err)
	}

	getRenamedResp, err := client.GetSession(ctx, &pb.GetSessionRequest{Id: createResp.Session.Id})
	if err != nil {
		t.Fatalf("failed to get renamed session: %v", err)
	}
	if getRenamedResp.Session.Title != "Renamed workflow session" {
		t.Errorf("expected updated title 'Renamed workflow session', got %q", getRenamedResp.Session.Title)
	}
}

func TestGrpcServer_ExecuteWorkflow(t *testing.T) {
	sessionRepo := &mockSessionRepo{sessions: make(map[string]*domain.ChatSession)}
	providerRepo := &mockProviderRepo{}
	telemetryRepo := &mockTelemetryRepo{}
	llmClient := &mockLLMClient{}
	mcpExecutor := &mockMCPExecutor{}

	workflowUseCase := mustNewWorkflow(t, usecase.WorkflowDeps{
		Sessions:    sessionRepo,
		Providers:   providerRepo,
		Telemetry:   telemetryRepo,
		LLM:         llmClient,
		MCPExecutor: mcpExecutor,
	})

	sessionID := "11111111-2222-3333-4444-555555555555"
	_ = sessionRepo.CreateSession(context.Background(), &domain.ChatSession{ID: sessionID, Title: "Session"})

	llmClient.decision = &usecase.LLMDecision{
		Type:  usecase.DecisionFinalizeResponse,
		Token: "Final structured response from workflow tests",
	}

	lis, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("failed to listen: %v", err)
	}
	defer lis.Close()

	grpcServer := grpc.NewServer()
	srv := rpc.NewServer(sessionRepo, providerRepo, nil, nil, telemetryRepo, nil, nil, nil, nil, nil, nil, workflowUseCase)
	pb.RegisterDaemonServiceServer(grpcServer, srv)

	go func() {
		_ = grpcServer.Serve(lis)
	}()
	defer grpcServer.GracefulStop()

	conn, err := grpc.NewClient(lis.Addr().String(), grpc.WithTransportCredentials(insecure.NewCredentials()))
	if err != nil {
		t.Fatalf("failed to dial: %v", err)
	}
	defer conn.Close()

	client := pb.NewDaemonServiceClient(conn)

	req := &pb.WorkflowRequest{
		SessionId: sessionID,
		Agent: &pb.Agent{
			Id:                 "agent-1",
			Name:               "Helper",
			SystemInstructions: "Run workflow test",
		},
	}

	stream, err := client.ExecuteWorkflow(context.Background(), req)
	if err != nil {
		t.Fatalf("failed to start workflow stream: %v", err)
	}

	var receivedTokens []string
	var finalResponse string

	for {
		resp, err := stream.Recv()
		if err == io.EOF {
			break
		}
		if err != nil {
			t.Fatalf("failed to receive from stream: %v", err)
		}

		if tokenEv, ok := resp.Event.(*pb.WorkflowResponse_Token); ok {
			receivedTokens = append(receivedTokens, tokenEv.Token)
		} else if finalEv, ok := resp.Event.(*pb.WorkflowResponse_FinalResponse); ok {
			finalResponse = finalEv.FinalResponse
		}
	}

	if finalResponse != "Final structured response from workflow tests" {
		t.Errorf("expected response 'Final structured response from workflow tests', got %q", finalResponse)
	}
	if len(receivedTokens) == 0 {
		t.Errorf("expected streamed tokens, got none")
	}
}

func TestGrpcServer_ArchiveSession(t *testing.T) {
	sessionRepo := &mockSessionRepo{sessions: make(map[string]*domain.ChatSession)}
	providerRepo := &mockProviderRepo{}
	telemetryRepo := &mockTelemetryRepo{}
	llmClient := &mockLLMClient{}

	archiveUseCase := usecase.NewArchiveChatSessionUseCase(sessionRepo, providerRepo, llmClient, nil)

	sessionID := "11111111-2222-3333-4444-555555555555"
	_ = sessionRepo.CreateSession(context.Background(), &domain.ChatSession{ID: sessionID, Title: "Session"})

	llmClient.decision = &usecase.LLMDecision{
		Type:  usecase.DecisionFinalizeResponse,
		Token: "Mocked conversation summary",
	}

	lis, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("failed to listen: %v", err)
	}
	defer lis.Close()

	grpcServer := grpc.NewServer()
	srv := rpc.NewServer(sessionRepo, providerRepo, nil, nil, telemetryRepo, nil, nil, nil, nil, archiveUseCase, nil, nil)
	pb.RegisterDaemonServiceServer(grpcServer, srv)

	go func() {
		_ = grpcServer.Serve(lis)
	}()
	defer grpcServer.GracefulStop()

	conn, err := grpc.NewClient(lis.Addr().String(), grpc.WithTransportCredentials(insecure.NewCredentials()))
	if err != nil {
		t.Fatalf("failed to dial: %v", err)
	}
	defer conn.Close()

	client := pb.NewDaemonServiceClient(conn)

	_, err = client.ArchiveSession(context.Background(), &pb.ArchiveSessionRequest{
		SessionId:       sessionID,
		MaxHistoryLimit: 5,
	})
	if err != nil {
		t.Fatalf("failed to archive session: %v", err)
	}
}

// In-line Mocks to satisfy repository boundaries in RPC package tests
type mockSessionRepo struct {
	mu       sync.Mutex
	sessions map[string]*domain.ChatSession
	messages map[string][]*domain.Message
}

func (m *mockSessionRepo) CreateSession(ctx context.Context, session *domain.ChatSession) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.sessions[session.ID] = session
	return nil
}

func (m *mockSessionRepo) GetSession(ctx context.Context, id string) (*domain.ChatSession, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	s, ok := m.sessions[id]
	if !ok {
		return nil, domain.ErrSessionNotFound
	}
	return s, nil
}

func (m *mockSessionRepo) ListSessions(ctx context.Context) ([]*domain.ChatSession, error) {
	return nil, nil
}

func (m *mockSessionRepo) DeleteSession(ctx context.Context, id string) error {
	return nil
}

func (m *mockSessionRepo) UpdateSessionTitle(ctx context.Context, id string, title string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	s, ok := m.sessions[id]
	if !ok {
		return domain.ErrSessionNotFound
	}
	s.Title = title
	return nil
}

func (m *mockSessionRepo) SaveMessage(ctx context.Context, message *domain.Message) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.messages == nil {
		m.messages = make(map[string][]*domain.Message)
	}
	m.messages[message.SessionID] = append(m.messages[message.SessionID], message)
	return nil
}

func (m *mockSessionRepo) GetSessionMessages(ctx context.Context, sessionID string) ([]*domain.Message, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	return m.messages[sessionID], nil
}

type mockProviderRepo struct{}

func (m *mockProviderRepo) SaveProvider(ctx context.Context, provider *domain.LLMProviderConfig) error {
	return nil
}

func (m *mockProviderRepo) GetProvider(ctx context.Context, id string) (*domain.LLMProviderConfig, error) {
	return nil, nil
}

func (m *mockProviderRepo) GetActiveProvider(ctx context.Context) (*domain.LLMProviderConfig, error) {
	return &domain.LLMProviderConfig{Provider: domain.ProviderGemini, IsActive: true}, nil
}

func (m *mockProviderRepo) ListProviders(ctx context.Context) ([]*domain.LLMProviderConfig, error) {
	return nil, nil
}

func (m *mockProviderRepo) DeleteProvider(ctx context.Context, id string) error {
	return nil
}

type mockTelemetryRepo struct{}

func (m *mockTelemetryRepo) LogLLMCall(ctx context.Context, log *domain.LLMCallTelemetry) error {
	return nil
}
func (m *mockTelemetryRepo) LogToolCall(ctx context.Context, log *domain.ToolCallTelemetry) error {
	return nil
}
func (m *mockTelemetryRepo) GetLLMCalls(ctx context.Context, sessionID string) ([]*domain.LLMCallTelemetry, error) {
	return nil, nil
}
func (m *mockTelemetryRepo) GetToolCalls(ctx context.Context, sessionID string) ([]*domain.ToolCallTelemetry, error) {
	return nil, nil
}
func (m *mockTelemetryRepo) GetToolCallsByLLMCall(ctx context.Context, llmCallID string) ([]*domain.ToolCallTelemetry, error) {
	return nil, nil
}

type mockLLMClient struct {
	decision *usecase.LLMDecision
}

func (m *mockLLMClient) Generate(ctx context.Context, provider *domain.LLMProviderConfig, modelName string, systemInstruction string, history []*domain.Message, tools []domain.ToolDefinition, onToken usecase.TokenStreamFunc) (*usecase.LLMDecision, error) {
	if onToken != nil && m.decision != nil && m.decision.Type == usecase.DecisionFinalizeResponse && m.decision.Token != "" {
		onToken(m.decision.Token)
	}
	return m.decision, nil
}

type mockMCPExecutor struct{}

func (m *mockMCPExecutor) ExecuteTool(ctx context.Context, serverName string, toolName string, arguments string) (*usecase.MCPResult, error) {
	return nil, nil
}

func TestGrpcServer_ApproveToolCall(t *testing.T) {
	sessionRepo := &mockSessionRepo{
		sessions: make(map[string]*domain.ChatSession),
	}
	providerRepo := &mockProviderRepo{}
	approvalRepo := &mockApprovalRepo{
		approvals: make(map[string]*domain.ToolApproval),
	}
	registry := rpc.NewApprovalRegistry()

	lis, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("failed to listen: %v", err)
	}
	defer lis.Close()

	grpcServer := grpc.NewServer()
	srv := rpc.NewServer(sessionRepo, providerRepo, nil, nil, nil, nil, approvalRepo, registry, nil, nil, nil, nil)
	pb.RegisterDaemonServiceServer(grpcServer, srv)

	go func() {
		_ = grpcServer.Serve(lis)
	}()
	defer grpcServer.GracefulStop()

	conn, err := grpc.NewClient(lis.Addr().String(), grpc.WithTransportCredentials(insecure.NewCredentials()))
	if err != nil {
		t.Fatalf("failed to dial: %v", err)
	}
	defer conn.Close()

	client := pb.NewDaemonServiceClient(conn)

	// Save a mock pending approval
	approvalID := "approval-1"
	approvalRepo.approvals[approvalID] = &domain.ToolApproval{
		ID:            approvalID,
		SessionID:     "sess-1",
		MCPServerName: "filesystem",
		ToolName:      "write_file",
		Arguments:     "{}",
		Status:        domain.ApprovalPending,
	}

	// Register first (as the workflow does before notifying the client), then park the waiter
	registry.Register(approvalID)
	done := make(chan bool)
	go func() {
		approved, _ := registry.Wait(context.Background(), approvalID)
		done <- approved
	}()

	// Trigger approval via gRPC
	_, err = client.ApproveToolCall(context.Background(), &pb.ApproveToolCallRequest{
		ApprovalId: approvalID,
		Approved:   true,
	})
	if err != nil {
		t.Fatalf("ApproveToolCall failed: %v", err)
	}

	// A pending approval nobody is waiting for (expired or daemon restarted) must be reported
	orphanID := "approval-orphan"
	approvalRepo.approvals[orphanID] = &domain.ToolApproval{ID: orphanID, SessionID: "sess-1", Status: domain.ApprovalPending}
	_, err = client.ApproveToolCall(context.Background(), &pb.ApproveToolCallRequest{ApprovalId: orphanID, Approved: true})
	if status.Code(err) != codes.FailedPrecondition {
		t.Errorf("expected FailedPrecondition for approval with no waiter, got %v", err)
	}

	select {
	case result := <-done:
		if !result {
			t.Error("expected tool approval verdict to be true, got false")
		}
	case <-time.After(2 * time.Second):
		t.Error("timed out waiting for approval registry resolution")
	}
}

type mockApprovalRepo struct {
	approvals map[string]*domain.ToolApproval
}

func (m *mockApprovalRepo) SaveApproval(ctx context.Context, approval *domain.ToolApproval) error {
	m.approvals[approval.ID] = approval
	return nil
}

func (m *mockApprovalRepo) GetApproval(ctx context.Context, id string) (*domain.ToolApproval, error) {
	app, ok := m.approvals[id]
	if !ok {
		return nil, errors.New("not found")
	}
	return app, nil
}

type mockModelRepo struct {
	mu     sync.Mutex
	models map[string]*domain.LLMModel
}

func newMockModelRepo() *mockModelRepo {
	return &mockModelRepo{models: make(map[string]*domain.LLMModel)}
}

func (m *mockModelRepo) SaveModel(ctx context.Context, model *domain.LLMModel) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.models[model.ID] = model
	return nil
}

func (m *mockModelRepo) GetModel(ctx context.Context, id string) (*domain.LLMModel, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	model, ok := m.models[id]
	if !ok {
		return nil, errors.New("model not found")
	}
	return model, nil
}

func (m *mockModelRepo) ListModels(ctx context.Context, providerID string) ([]*domain.LLMModel, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var res []*domain.LLMModel
	for _, model := range m.models {
		if providerID == "" || model.ProviderID == providerID {
			res = append(res, model)
		}
	}
	return res, nil
}

func (m *mockModelRepo) ListActiveModels(ctx context.Context) ([]*domain.LLMModel, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var res []*domain.LLMModel
	for _, model := range m.models {
		if model.IsActive {
			res = append(res, model)
		}
	}
	return res, nil
}

func (m *mockModelRepo) DeleteModel(ctx context.Context, id string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.models, id)
	return nil
}

func (m *mockModelRepo) SetModelActive(ctx context.Context, id string, isActive bool) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	model, ok := m.models[id]
	if !ok {
		return errors.New("model not found")
	}
	model.IsActive = isActive
	return nil
}

func TestGrpcServer_LLMModelOperations(t *testing.T) {
	modelRepo := newMockModelRepo()
	sessionRepo := &mockSessionRepo{sessions: make(map[string]*domain.ChatSession)}
	providerRepo := &mockProviderRepo{}

	lis, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("failed to listen: %v", err)
	}
	defer lis.Close()

	grpcServer := grpc.NewServer()
	srv := rpc.NewServer(sessionRepo, providerRepo, modelRepo, nil, nil, nil, nil, nil, nil, nil, nil, nil)
	pb.RegisterDaemonServiceServer(grpcServer, srv)

	go func() {
		_ = grpcServer.Serve(lis)
	}()
	defer grpcServer.GracefulStop()

	conn, err := grpc.NewClient(lis.Addr().String(), grpc.WithTransportCredentials(insecure.NewCredentials()))
	if err != nil {
		t.Fatalf("failed to dial: %v", err)
	}
	defer conn.Close()

	client := pb.NewDaemonServiceClient(conn)
	ctx := context.Background()

	// 1. Save model
	_, err = client.SaveLLMModel(ctx, &pb.SaveLLMModelRequest{
		Model: &pb.LLMModel{
			Id:          "model-123",
			ProviderId:  "prov-gemini",
			ModelName:   "gemini-2.0-flash",
			DisplayName: "Gemini 2.0 Flash",
			IsActive:    true,
		},
	})
	if err != nil {
		t.Fatalf("SaveLLMModel failed: %v", err)
	}

	// 2. List models
	listResp, err := client.ListLLMModels(ctx, &pb.ListLLMModelsRequest{
		ProviderId: "prov-gemini",
	})
	if err != nil {
		t.Fatalf("ListLLMModels failed: %v", err)
	}
	if len(listResp.Models) != 1 || listResp.Models[0].ModelName != "gemini-2.0-flash" {
		t.Fatalf("unexpected models list: %+v", listResp.Models)
	}

	// 3. Toggle active
	_, err = client.SetLLMModelActive(ctx, &pb.SetLLMModelActiveRequest{
		Id:       "model-123",
		IsActive: false,
	})
	if err != nil {
		t.Fatalf("SetLLMModelActive failed: %v", err)
	}

	activeListResp, err := client.ListLLMModels(ctx, &pb.ListLLMModelsRequest{
		ActiveOnly: true,
	})
	if err != nil {
		t.Fatalf("ListLLMModels active_only failed: %v", err)
	}
	if len(activeListResp.Models) != 0 {
		t.Fatalf("expected 0 active models after toggle, got %d", len(activeListResp.Models))
	}

	// 4. Delete model
	_, err = client.DeleteLLMModel(ctx, &pb.DeleteLLMModelRequest{
		Id: "model-123",
	})
	if err != nil {
		t.Fatalf("DeleteLLMModel failed: %v", err)
	}

	finalList, err := client.ListLLMModels(ctx, &pb.ListLLMModelsRequest{
		ProviderId: "prov-gemini",
	})
	if err != nil {
		t.Fatalf("ListLLMModels after delete failed: %v", err)
	}
	if len(finalList.Models) != 0 {
		t.Fatalf("expected 0 models after deletion, got %d", len(finalList.Models))
	}
}

type mockProviderRepoWithData struct {
	providers []*domain.LLMProviderConfig
}

func (m *mockProviderRepoWithData) SaveProvider(ctx context.Context, provider *domain.LLMProviderConfig) error {
	m.providers = append(m.providers, provider)
	return nil
}

func (m *mockProviderRepoWithData) GetProvider(ctx context.Context, id string) (*domain.LLMProviderConfig, error) {
	for _, p := range m.providers {
		if p.ID == id {
			return p, nil
		}
	}
	return nil, errors.New("not found")
}

func (m *mockProviderRepoWithData) GetActiveProvider(ctx context.Context) (*domain.LLMProviderConfig, error) {
	for _, p := range m.providers {
		if p.IsActive {
			return p, nil
		}
	}
	return nil, errors.New("no active provider")
}

func (m *mockProviderRepoWithData) ListProviders(ctx context.Context) ([]*domain.LLMProviderConfig, error) {
	return m.providers, nil
}

func (m *mockProviderRepoWithData) DeleteProvider(ctx context.Context, id string) error {
	return nil
}

func TestGrpcServer_LLMModelProviderResolution(t *testing.T) {
	realGeminiID := "gemini-real-1111-2222-333333333333"
	providerRepo := &mockProviderRepoWithData{
		providers: []*domain.LLMProviderConfig{
			{ID: realGeminiID, Provider: domain.ProviderGemini, IsActive: true},
		},
	}
	modelRepo := newMockModelRepo()
	sessionRepo := &mockSessionRepo{sessions: make(map[string]*domain.ChatSession)}

	lis, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("failed to listen: %v", err)
	}
	defer lis.Close()

	grpcServer := grpc.NewServer()
	srv := rpc.NewServer(sessionRepo, providerRepo, modelRepo, nil, nil, nil, nil, nil, nil, nil, nil, nil)
	pb.RegisterDaemonServiceServer(grpcServer, srv)

	go func() {
		_ = grpcServer.Serve(lis)
	}()
	defer grpcServer.GracefulStop()

	conn, err := grpc.NewClient(lis.Addr().String(), grpc.WithTransportCredentials(insecure.NewCredentials()))
	if err != nil {
		t.Fatalf("failed to dial: %v", err)
	}
	defer conn.Close()

	client := pb.NewDaemonServiceClient(conn)
	ctx := context.Background()

	// Save model with provider slug "provider-gemini"
	_, err = client.SaveLLMModel(ctx, &pb.SaveLLMModelRequest{
		Model: &pb.LLMModel{
			Id:          "model-slug-1",
			ProviderId:  "provider-gemini",
			ModelName:   "gemini-2.0-flash",
			DisplayName: "Gemini 2.0 Flash",
			IsActive:    true,
		},
	})
	if err != nil {
		t.Fatalf("SaveLLMModel with slug failed: %v", err)
	}

	savedModel, err := modelRepo.GetModel(ctx, "model-slug-1")
	if err != nil {
		t.Fatalf("model not found in repo: %v", err)
	}
	if savedModel.ProviderID != realGeminiID {
		t.Errorf("expected model ProviderID to be resolved to %s, got %s", realGeminiID, savedModel.ProviderID)
	}

	// Listing models by slug should also work
	listResp, err := client.ListLLMModels(ctx, &pb.ListLLMModelsRequest{
		ProviderId: "provider-gemini",
	})
	if err != nil {
		t.Fatalf("ListLLMModels by slug failed: %v", err)
	}
	if len(listResp.Models) != 1 || listResp.Models[0].Id != "model-slug-1" {
		t.Errorf("expected 1 model listed by slug, got %d", len(listResp.Models))
	}
}

type mockMCPServerRepo struct {
	servers map[string]*domain.MCPServer
}

func (m *mockMCPServerRepo) SaveServer(ctx context.Context, s *domain.MCPServer) error {
	m.servers[s.Name] = s
	return nil
}
func (m *mockMCPServerRepo) GetServer(ctx context.Context, name string) (*domain.MCPServer, error) {
	s, ok := m.servers[name]
	if !ok {
		return nil, domain.ErrMcpServerNotFound
	}
	return s, nil
}
func (m *mockMCPServerRepo) ListServers(ctx context.Context) ([]*domain.MCPServer, error) {
	var res []*domain.MCPServer
	for _, s := range m.servers {
		res = append(res, s)
	}
	return res, nil
}
func (m *mockMCPServerRepo) DeleteServer(ctx context.Context, name string) error {
	delete(m.servers, name)
	return nil
}

type mockMCPServerMgr struct {
	started map[string]*domain.MCPServer
}

func (m *mockMCPServerMgr) StartServer(ctx context.Context, s *domain.MCPServer) error {
	m.started[s.Name] = s
	return nil
}
func (m *mockMCPServerMgr) StopServer(ctx context.Context, name string) error {
	delete(m.started, name)
	return nil
}
func (m *mockMCPServerMgr) GetRunningServers(ctx context.Context) ([]string, error) {
	var res []string
	for k := range m.started {
		res = append(res, k)
	}
	return res, nil
}
func (m *mockMCPServerMgr) GetServerTools(ctx context.Context, serverName string) ([]domain.ToolDefinition, error) {
	return nil, nil
}
func (m *mockMCPServerMgr) ListActiveTools(ctx context.Context) ([]domain.ToolDefinition, error) {
	return nil, nil
}
func (m *mockMCPServerMgr) ResolveTool(ctx context.Context, name string) (string, string, bool) {
	return "", "", false
}

type mockConfigWriter struct {
	savedServers []*domain.MCPServer
}

func (m *mockConfigWriter) SaveConfig(ctx context.Context, servers []*domain.MCPServer, providers []*domain.LLMProviderConfig) error {
	m.savedServers = servers
	return nil
}

func TestGrpcServer_MCPServerOperationsWithUseCase(t *testing.T) {
	repo := &mockMCPServerRepo{servers: make(map[string]*domain.MCPServer)}
	mgr := &mockMCPServerMgr{started: make(map[string]*domain.MCPServer)}
	writer := &mockConfigWriter{}
	providerRepo := &mockProviderRepo{}

	manageUseCase := usecase.NewManageMCPServerUseCase(repo, mgr, providerRepo, writer)

	lis, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("failed to listen: %v", err)
	}
	defer lis.Close()

	grpcServer := grpc.NewServer()
	srv := rpc.NewServerWithConfig(rpc.ServerConfig{
		MCPRepo:          repo,
		ProviderRepo:     providerRepo,
		ManageMCPUseCase: manageUseCase,
	})
	pb.RegisterDaemonServiceServer(grpcServer, srv)

	go func() {
		_ = grpcServer.Serve(lis)
	}()
	defer grpcServer.GracefulStop()

	conn, err := grpc.NewClient(lis.Addr().String(), grpc.WithTransportCredentials(insecure.NewCredentials()))
	if err != nil {
		t.Fatalf("failed to dial: %v", err)
	}
	defer conn.Close()

	client := pb.NewDaemonServiceClient(conn)
	ctx := context.Background()

	// 1. SaveMCPServer (active)
	_, err = client.SaveMCPServer(ctx, &pb.SaveMCPServerRequest{
		Server: &pb.MCPServer{
			Name:          "filesystem",
			Transport:     "STDIO",
			ExecutionPath: "npx",
			Args:          []string{"-y", "@modelcontextprotocol/server-filesystem"},
			IsActive:      true,
			TrustStatus:   "TRUSTED",
		},
	})
	if err != nil {
		t.Fatalf("SaveMCPServer failed: %v", err)
	}

	// Verify started in manager
	if _, ok := mgr.started["filesystem"]; !ok {
		t.Error("expected filesystem server to be started in manager")
	}

	// Verify written to config writer
	if len(writer.savedServers) != 1 || writer.savedServers[0].Name != "filesystem" {
		t.Errorf("expected filesystem server in writer, got: %+v", writer.savedServers)
	}

	// 2. ListMCPServers
	listResp, err := client.ListMCPServers(ctx, &pb.Empty{})
	if err != nil {
		t.Fatalf("ListMCPServers failed: %v", err)
	}
	if len(listResp.Servers) != 1 || listResp.Servers[0].Name != "filesystem" {
		t.Errorf("expected 1 server listed, got: %+v", listResp.Servers)
	}

	// 3. TrustMCPServer (Block)
	_, err = client.TrustMCPServer(ctx, &pb.TrustMCPServerRequest{
		Name:        "filesystem",
		TrustStatus: "BLOCKED",
	})
	if err != nil {
		t.Fatalf("TrustMCPServer failed: %v", err)
	}
	if _, ok := mgr.started["filesystem"]; ok {
		t.Error("expected blocked server to be stopped in manager")
	}

	// 4. DeleteMCPServer
	_, err = client.DeleteMCPServer(ctx, &pb.DeleteMCPServerRequest{
		Name: "filesystem",
	})
	if err != nil {
		t.Fatalf("DeleteMCPServer failed: %v", err)
	}
	if len(writer.savedServers) != 0 {
		t.Errorf("expected 0 servers in writer after deletion, got %d", len(writer.savedServers))
	}
}

func mustNewWorkflow(t *testing.T, deps usecase.WorkflowDeps) *usecase.ExecuteAgentWorkflowUseCase {
	t.Helper()
	uc, err := usecase.NewExecuteAgentWorkflowUseCase(deps)
	if err != nil {
		t.Fatalf("NewExecuteAgentWorkflowUseCase: %v", err)
	}
	return uc
}
