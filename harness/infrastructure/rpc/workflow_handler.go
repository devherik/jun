// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
	"github.com/devherik/jun-harness/infrastructure/rpc/pb"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

// WorkflowHandler handles gRPC streaming requests for agent workflow execution.
type WorkflowHandler struct {
	workflowUseCase *usecase.ExecuteAgentWorkflowUseCase
}

// NewWorkflowHandler creates a new WorkflowHandler instance.
func NewWorkflowHandler(workflowUseCase *usecase.ExecuteAgentWorkflowUseCase) *WorkflowHandler {
	return &WorkflowHandler{
		workflowUseCase: workflowUseCase,
	}
}

// ExecuteWorkflow triggers the agent execution reasoning loop, streaming event frames back over the network.
func (h *WorkflowHandler) ExecuteWorkflow(req *pb.WorkflowRequest, stream pb.DaemonService_ExecuteWorkflowServer) error {
	if req.GetAgent() == nil {
		return status.Error(codes.InvalidArgument, "agent is required")
	}

	var allowedTools []domain.ToolDefinition
	for _, t := range req.Agent.AllowedTools {
		allowedTools = append(allowedTools, domain.ToolDefinition{
			Name:        t.Name,
			Description: t.Description,
			InputSchema: t.InputSchema,
		})
	}

	agent := &domain.Agent{
		ID:                 req.Agent.Id,
		Name:               req.Agent.Name,
		SystemInstructions: req.Agent.SystemInstructions,
		AllowedTools:       allowedTools,
	}

	wrapper := &grpcWorkflowStream{grpcStream: stream}

	workflowReq := usecase.ExecuteWorkflowRequest{
		SessionID:     req.SessionId,
		Agent:         agent,
		ModelOverride: req.ModelOverride,
		UserPrompt:    req.UserPrompt,
		Stream:        wrapper,
	}

	if err := h.workflowUseCase.Execute(stream.Context(), workflowReq); err != nil {
		wrapper.OnError(err)
		return ToStatus(err)
	}

	return nil
}

type grpcWorkflowStream struct {
	grpcStream pb.DaemonService_ExecuteWorkflowServer
	errSent    bool
}

func (s *grpcWorkflowStream) OnToken(token string) error {
	return s.grpcStream.Send(&pb.WorkflowResponse{
		Event: &pb.WorkflowResponse_Token{
			Token: token,
		},
	})
}

func (s *grpcWorkflowStream) OnToolStart(toolName string, args string) error {
	return s.grpcStream.Send(&pb.WorkflowResponse{
		Event: &pb.WorkflowResponse_ToolStart{
			ToolStart: &pb.ToolStartEvent{
				ToolName:  toolName,
				Arguments: args,
			},
		},
	})
}

func (s *grpcWorkflowStream) OnToolComplete(toolName, result string, status domain.ToolCallStatus, durationMs int64) error {
	return s.grpcStream.Send(&pb.WorkflowResponse{
		Event: &pb.WorkflowResponse_ToolComplete{
			ToolComplete: &pb.ToolCompleteEvent{
				ToolName:   toolName,
				Result:     result,
				DurationMs: durationMs,
				Status:     string(status),
			},
		},
	})
}

func (s *grpcWorkflowStream) OnFinalResponse(content string) error {
	return s.grpcStream.Send(&pb.WorkflowResponse{
		Event: &pb.WorkflowResponse_FinalResponse{
			FinalResponse: content,
		},
	})
}

func (s *grpcWorkflowStream) OnError(err error) {
	if s.errSent {
		return
	}
	s.errSent = true
	_ = s.grpcStream.Send(&pb.WorkflowResponse{
		Event: &pb.WorkflowResponse_Error{
			Error: err.Error(),
		},
	})
}

func (s *grpcWorkflowStream) OnToolApprovalRequired(approvalID string, mcpServerName string, toolName string, args string) error {
	return s.grpcStream.Send(&pb.WorkflowResponse{
		Event: &pb.WorkflowResponse_ToolApprovalRequired{
			ToolApprovalRequired: &pb.ToolApprovalRequiredEvent{
				ApprovalId:    approvalID,
				McpServerName: mcpServerName,
				ToolName:      toolName,
				Arguments:     args,
			},
		},
	})
}

// --- Server gRPC Method Delegations ---

func (s *Server) ExecuteWorkflow(req *pb.WorkflowRequest, stream pb.DaemonService_ExecuteWorkflowServer) error {
	return s.workflow.ExecuteWorkflow(req, stream)
}
