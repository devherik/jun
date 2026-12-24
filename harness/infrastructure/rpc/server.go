// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"context"

	"github.com/devherik/jun/harness/core/usecase"
	"github.com/devherik/jun/harness/infrastructure/rpc/pb"
)

// Server implements the generated pb.DaemonServiceServer interface by composing domain-specific sub-handlers.
type Server struct {
	pb.UnimplementedDaemonServiceServer

	session   *SessionHandler
	llm       *LLMHandler
	mcp       *MCPHandler
	workflow  *WorkflowHandler
	rag       *RAGHandler
	telemetry *TelemetryHandler
	config    *ConfigHandler
	security  *SecurityHandler
}

// ServerConfig provides an aggregated configuration struct for building a Server instance.
type ServerConfig struct {
	SessionRepo          usecase.SessionRepository
	ProviderRepo         usecase.LLMProviderRepository
	ModelRepo            usecase.LLMModelRepository
	MCPRepo              usecase.MCPServerRepository
	TelemetryRepo        usecase.TelemetryRepository
	RAGRepo              usecase.RAGRepository
	ApprovalRepo         usecase.ToolApprovalRepository
	ApprovalRegistry     *ApprovalRegistry
	SecurityRepo         usecase.SecurityRepository
	ArchiveUseCase       *usecase.ArchiveChatSessionUseCase
	SyncUseCase          *usecase.SynchronizeConfigurationUseCase
	WorkflowUseCase      *usecase.ExecuteAgentWorkflowUseCase
	IndexUseCase         *usecase.IndexDocumentUseCase
	ManageMCPUseCase     *usecase.ManageMCPServerUseCase
	CreateSessionUseCase *usecase.CreateSessionUseCase
	DeleteSessionUseCase *usecase.DeleteSessionUseCase
	ManageLLMUseCase     *usecase.ManageLLMUseCase
	MCPManager           usecase.MCPServerManager
}

// NewServer creates a new gRPC Server instance, wiring all specialized sub-handlers.
func NewServer(
	sessionRepo usecase.SessionRepository,
	providerRepo usecase.LLMProviderRepository,
	modelRepo usecase.LLMModelRepository,
	mcpRepo usecase.MCPServerRepository,
	telemetryRepo usecase.TelemetryRepository,
	ragRepo usecase.RAGRepository,
	approvalRepo usecase.ToolApprovalRepository,
	approvalRegistry *ApprovalRegistry,
	securityRepo usecase.SecurityRepository,
	archiveUseCase *usecase.ArchiveChatSessionUseCase,
	syncUseCase *usecase.SynchronizeConfigurationUseCase,
	workflowUseCase *usecase.ExecuteAgentWorkflowUseCase,
) *Server {
	return NewServerWithConfig(ServerConfig{
		SessionRepo:      sessionRepo,
		ProviderRepo:     providerRepo,
		ModelRepo:        modelRepo,
		MCPRepo:          mcpRepo,
		TelemetryRepo:    telemetryRepo,
		RAGRepo:          ragRepo,
		ApprovalRepo:     approvalRepo,
		ApprovalRegistry: approvalRegistry,
		SecurityRepo:     securityRepo,
		ArchiveUseCase:   archiveUseCase,
		SyncUseCase:      syncUseCase,
		WorkflowUseCase:  workflowUseCase,
	})
}

// NewServerWithConfig constructs a Server instance from a ServerConfig struct.
func NewServerWithConfig(cfg ServerConfig) *Server {
	var indexUseCase *usecase.IndexDocumentUseCase = cfg.IndexUseCase
	if indexUseCase == nil && cfg.RAGRepo != nil {
		indexUseCase = usecase.NewIndexDocumentUseCase(cfg.RAGRepo)
	}

	createSessionUC := cfg.CreateSessionUseCase
	if createSessionUC == nil && cfg.SessionRepo != nil {
		createSessionUC = usecase.NewCreateSessionUseCase(cfg.SessionRepo)
	}

	deleteSessionUC := cfg.DeleteSessionUseCase
	if deleteSessionUC == nil && cfg.SessionRepo != nil {
		deleteSessionUC = usecase.NewDeleteSessionUseCase(cfg.SessionRepo, cfg.RAGRepo)
	}

	manageLLMUC := cfg.ManageLLMUseCase
	if manageLLMUC == nil && (cfg.ProviderRepo != nil || cfg.ModelRepo != nil) {
		manageLLMUC = usecase.NewManageLLMUseCase(cfg.ProviderRepo, cfg.ModelRepo)
	}

	return &Server{
		session:   NewSessionHandlerWithUseCases(cfg.SessionRepo, cfg.ArchiveUseCase, createSessionUC, deleteSessionUC),
		llm:       NewLLMHandler(cfg.ProviderRepo, cfg.ModelRepo, manageLLMUC),
		mcp:       NewMCPHandler(cfg.MCPRepo, cfg.ApprovalRepo, cfg.ApprovalRegistry, cfg.SecurityRepo, cfg.ManageMCPUseCase, cfg.MCPManager),
		workflow:  NewWorkflowHandler(cfg.WorkflowUseCase),
		rag:       NewRAGHandler(cfg.RAGRepo, indexUseCase),
		telemetry: NewTelemetryHandler(cfg.TelemetryRepo),
		config:    NewConfigHandler(cfg.SyncUseCase),
		security:  NewSecurityHandler(cfg.SecurityRepo),
	}
}

// --- Security gRPC Delegations ---

func (s *Server) GetSecuritySettings(ctx context.Context, req *pb.Empty) (*pb.SecuritySettings, error) {
	return s.security.GetSecuritySettings(ctx, req)
}

func (s *Server) UpdateSecuritySettings(ctx context.Context, req *pb.UpdateSecuritySettingsRequest) (*pb.SecuritySettings, error) {
	return s.security.UpdateSecuritySettings(ctx, req)
}

func (s *Server) ListSafeCommands(ctx context.Context, req *pb.Empty) (*pb.ListSafeCommandsResponse, error) {
	return s.security.ListSafeCommands(ctx, req)
}

func (s *Server) AddSafeCommand(ctx context.Context, req *pb.AddSafeCommandRequest) (*pb.SafeCommand, error) {
	return s.security.AddSafeCommand(ctx, req)
}

func (s *Server) DeleteSafeCommand(ctx context.Context, req *pb.DeleteSafeCommandRequest) (*pb.Empty, error) {
	return s.security.DeleteSafeCommand(ctx, req)
}
