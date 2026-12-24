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

// ConfigHandler handles gRPC requests for configuration synchronization.
type ConfigHandler struct {
	syncUseCase *usecase.SynchronizeConfigurationUseCase
}

// NewConfigHandler creates a new ConfigHandler instance.
func NewConfigHandler(syncUseCase *usecase.SynchronizeConfigurationUseCase) *ConfigHandler {
	return &ConfigHandler{
		syncUseCase: syncUseCase,
	}
}

// SyncConfiguration triggers physical synchronization of configuration settings.
func (h *ConfigHandler) SyncConfiguration(ctx context.Context, req *pb.Empty) (*pb.Empty, error) {
	if h.syncUseCase == nil {
		return nil, status.Error(codes.Internal, "sync configuration use case is not initialized")
	}
	if err := h.syncUseCase.Execute(ctx); err != nil {
		return nil, ToStatus(err)
	}
	return &pb.Empty{}, nil
}

// --- Server gRPC Method Delegations ---

func (s *Server) SyncConfiguration(ctx context.Context, req *pb.Empty) (*pb.Empty, error) {
	return s.config.SyncConfiguration(ctx, req)
}
