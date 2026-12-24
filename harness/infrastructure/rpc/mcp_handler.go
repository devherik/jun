// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"context"
	"encoding/json"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
	"github.com/devherik/jun/harness/infrastructure/rpc/pb"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

// MCPHandler handles gRPC requests for MCP servers and tool approval gates.
type MCPHandler struct {
	mcpRepo          usecase.MCPServerRepository
	approvalRepo     usecase.ToolApprovalRepository
	approvalRegistry *ApprovalRegistry
	securityRepo     usecase.SecurityRepository
	manageUseCase    *usecase.ManageMCPServerUseCase
	mcpManager       usecase.MCPServerManager
}

// NewMCPHandler creates a new MCPHandler instance.
func NewMCPHandler(
	mcpRepo usecase.MCPServerRepository,
	approvalRepo usecase.ToolApprovalRepository,
	approvalRegistry *ApprovalRegistry,
	securityRepo usecase.SecurityRepository,
	manageUseCase *usecase.ManageMCPServerUseCase,
	mcpManager usecase.MCPServerManager,
) *MCPHandler {
	return &MCPHandler{
		mcpRepo:          mcpRepo,
		approvalRepo:     approvalRepo,
		approvalRegistry: approvalRegistry,
		securityRepo:     securityRepo,
		manageUseCase:    manageUseCase,
		mcpManager:       mcpManager,
	}
}

// SaveMCPServer registers or updates an MCP server configuration.
func (h *MCPHandler) SaveMCPServer(ctx context.Context, req *pb.SaveMCPServerRequest) (*pb.Empty, error) {
	if req.GetServer() == nil {
		return nil, status.Error(codes.InvalidArgument, "server is required")
	}
	server := &domain.MCPServer{
		Name:          req.Server.Name,
		Transport:     domain.MCPTransport(req.Server.Transport),
		ExecutionPath: req.Server.ExecutionPath,
		Args:          req.Server.Args,
		Env:           req.Server.GetEnv(),
		Headers:       req.Server.GetHeaders(),
		IsActive:      req.Server.IsActive,
		// TrustStatus is deliberately not taken from the request: trust changes only through
		// TrustMCPServer or a passing audit, so a save can never self-approve a server.
	}

	if h.manageUseCase != nil {
		if err := h.manageUseCase.SaveServer(ctx, server); err != nil {
			return nil, ToStatus(err)
		}
		return &pb.Empty{}, nil
	}

	if err := h.mcpRepo.SaveServer(ctx, server); err != nil {
		return nil, ToStatus(err)
	}
	return &pb.Empty{}, nil
}

// ListMCPServers retrieves all MCP configurations, enriched with runtime status and discovered tools.
func (h *MCPHandler) ListMCPServers(ctx context.Context, req *pb.Empty) (*pb.ListMCPServersResponse, error) {
	servers, err := h.mcpRepo.ListServers(ctx)
	if err != nil {
		return nil, ToStatus(err)
	}

	runningMap := make(map[string]bool)
	if h.mcpManager != nil {
		running, _ := h.mcpManager.GetRunningServers(ctx)
		for _, r := range running {
			runningMap[r] = true
		}
	}

	var pbServers []*pb.MCPServer
	for _, s := range servers {
		pbServer := mapServerToPb(s)
		pbServer.IsRunning = runningMap[s.Name]

		if h.mcpManager != nil {
			tools, _ := h.mcpManager.GetServerTools(ctx, s.Name)
			for _, t := range tools {
				pbServer.Tools = append(pbServer.Tools, &pb.ToolDefinition{
					Name:        t.Name,
					Description: t.Description,
					InputSchema: t.InputSchema,
				})
			}
		}

		pbServers = append(pbServers, pbServer)
	}
	return &pb.ListMCPServersResponse{
		Servers: pbServers,
	}, nil
}

// DeleteMCPServer deletes an MCP configuration.
func (h *MCPHandler) DeleteMCPServer(ctx context.Context, req *pb.DeleteMCPServerRequest) (*pb.Empty, error) {
	if h.manageUseCase != nil {
		if err := h.manageUseCase.DeleteServer(ctx, req.Name); err != nil {
			return nil, ToStatus(err)
		}
		return &pb.Empty{}, nil
	}

	if err := h.mcpRepo.DeleteServer(ctx, req.Name); err != nil {
		return nil, ToStatus(err)
	}
	return &pb.Empty{}, nil
}

// TrustMCPServer changes the trust status of an MCP server (e.g. TRUSTED, BLOCKED).
func (h *MCPHandler) TrustMCPServer(ctx context.Context, req *pb.TrustMCPServerRequest) (*pb.Empty, error) {
	if h.manageUseCase != nil {
		if err := h.manageUseCase.TrustServer(ctx, req.Name, domain.MCPTrustStatus(req.TrustStatus)); err != nil {
			return nil, ToStatus(err)
		}
		return &pb.Empty{}, nil
	}

	server, err := h.mcpRepo.GetServer(ctx, req.Name)
	if err != nil {
		return nil, ToStatus(err)
	}

	server.TrustStatus = domain.MCPTrustStatus(req.TrustStatus)
	if err := h.mcpRepo.SaveServer(ctx, server); err != nil {
		return nil, ToStatus(err)
	}

	return &pb.Empty{}, nil
}

// ApproveToolCall processes a human-in-the-loop approval decision.
func (h *MCPHandler) ApproveToolCall(ctx context.Context, req *pb.ApproveToolCallRequest) (*pb.Empty, error) {
	if h.approvalRepo == nil || h.approvalRegistry == nil {
		return nil, status.Error(codes.Internal, "approval registry is not initialized")
	}

	approval, err := h.approvalRepo.GetApproval(ctx, req.ApprovalId)
	if err != nil {
		return nil, ToStatus(err)
	}

	if approval.Status != domain.ApprovalPending {
		return nil, status.Errorf(codes.FailedPrecondition, "tool approval is already resolved: status=%s", approval.Status)
	}

	// Resolve the sync blocking channel inside the daemon registry
	if !h.approvalRegistry.Resolve(req.ApprovalId, req.Approved) {
		return nil, status.Error(codes.FailedPrecondition, "tool approval is no longer awaiting a decision (expired, cancelled or already answered)")
	}

	// If approved and requested to mark safe, persist pattern to safe commands. A one-off approval
	// of a chained/redirected command is still honored, but it never becomes an allowlist entry.
	if req.Approved && req.MarkSafe && h.securityRepo != nil && approval.ToolName == "run_terminal_command" {
		var args struct {
			Command string `json:"command"`
		}
		if err := json.Unmarshal([]byte(approval.Arguments), &args); err == nil && domain.ValidateSafeCommandPattern(args.Command) == nil {
			_, _ = h.securityRepo.AddSafeCommand(ctx, args.Command)
		}
	}

	return &pb.Empty{}, nil
}

// --- Server gRPC Method Delegations ---

func (s *Server) SaveMCPServer(ctx context.Context, req *pb.SaveMCPServerRequest) (*pb.Empty, error) {
	return s.mcp.SaveMCPServer(ctx, req)
}

func (s *Server) ListMCPServers(ctx context.Context, req *pb.Empty) (*pb.ListMCPServersResponse, error) {
	return s.mcp.ListMCPServers(ctx, req)
}

func (s *Server) DeleteMCPServer(ctx context.Context, req *pb.DeleteMCPServerRequest) (*pb.Empty, error) {
	return s.mcp.DeleteMCPServer(ctx, req)
}

func (s *Server) TrustMCPServer(ctx context.Context, req *pb.TrustMCPServerRequest) (*pb.Empty, error) {
	return s.mcp.TrustMCPServer(ctx, req)
}

func (s *Server) ApproveToolCall(ctx context.Context, req *pb.ApproveToolCallRequest) (*pb.Empty, error) {
	return s.mcp.ApproveToolCall(ctx, req)
}
