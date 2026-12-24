// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"context"

	"github.com/devherik/jun/harness/core/usecase"
	"github.com/devherik/jun/harness/infrastructure/rpc/pb"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

// TelemetryHandler handles gRPC requests for LLM and tool invocation telemetry.
type TelemetryHandler struct {
	telemetryRepo usecase.TelemetryRepository
}

// NewTelemetryHandler creates a new TelemetryHandler instance.
func NewTelemetryHandler(telemetryRepo usecase.TelemetryRepository) *TelemetryHandler {
	return &TelemetryHandler{
		telemetryRepo: telemetryRepo,
	}
}

// GetLLMCalls lists LLM call telemetries.
func (h *TelemetryHandler) GetLLMCalls(ctx context.Context, req *pb.GetLLMCallsRequest) (*pb.GetLLMCallsResponse, error) {
	if h.telemetryRepo == nil {
		return nil, status.Error(codes.Internal, "telemetry repository is not initialized")
	}

	calls, err := h.telemetryRepo.GetLLMCalls(ctx, req.SessionId)
	if err != nil {
		return nil, ToStatus(err)
	}

	var pbCalls []*pb.LLMCallTelemetry
	for _, c := range calls {
		pbCalls = append(pbCalls, mapLLMCallToPb(c))
	}
	return &pb.GetLLMCallsResponse{
		Calls: pbCalls,
	}, nil
}

// GetToolCalls lists Tool call telemetries.
func (h *TelemetryHandler) GetToolCalls(ctx context.Context, req *pb.GetToolCallsRequest) (*pb.GetToolCallsResponse, error) {
	if h.telemetryRepo == nil {
		return nil, status.Error(codes.Internal, "telemetry repository is not initialized")
	}

	calls, err := h.telemetryRepo.GetToolCalls(ctx, req.SessionId)
	if err != nil {
		return nil, ToStatus(err)
	}

	var pbCalls []*pb.ToolCallTelemetry
	for _, c := range calls {
		pbCalls = append(pbCalls, mapToolCallToPb(c))
	}
	return &pb.GetToolCallsResponse{
		Calls: pbCalls,
	}, nil
}

// --- Server gRPC Method Delegations ---

func (s *Server) GetLLMCalls(ctx context.Context, req *pb.GetLLMCallsRequest) (*pb.GetLLMCallsResponse, error) {
	return s.telemetry.GetLLMCalls(ctx, req)
}

func (s *Server) GetToolCalls(ctx context.Context, req *pb.GetToolCallsRequest) (*pb.GetToolCallsResponse, error) {
	return s.telemetry.GetToolCalls(ctx, req)
}
