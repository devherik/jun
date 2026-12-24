// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"context"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
	"github.com/devherik/jun-harness/infrastructure/rpc/pb"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

type SecurityHandler struct {
	securityRepo usecase.SecurityRepository
}

func NewSecurityHandler(securityRepo usecase.SecurityRepository) *SecurityHandler {
	return &SecurityHandler{
		securityRepo: securityRepo,
	}
}

func (h *SecurityHandler) GetSecuritySettings(ctx context.Context, req *pb.Empty) (*pb.SecuritySettings, error) {
	if h.securityRepo == nil {
		return nil, status.Error(codes.Internal, "security repository is not initialized")
	}

	settings, err := h.securityRepo.GetSecuritySettings(ctx)
	if err != nil {
		return nil, ToStatus(err)
	}

	return mapSecuritySettingsToPb(settings), nil
}

func (h *SecurityHandler) UpdateSecuritySettings(ctx context.Context, req *pb.UpdateSecuritySettingsRequest) (*pb.SecuritySettings, error) {
	if h.securityRepo == nil {
		return nil, status.Error(codes.Internal, "security repository is not initialized")
	}
	if req.Settings == nil {
		return nil, status.Error(codes.InvalidArgument, "settings payload cannot be nil")
	}

	settings := mapPbToSecuritySettings(req.Settings)
	if err := h.securityRepo.SaveSecuritySettings(ctx, settings); err != nil {
		return nil, ToStatus(err)
	}

	return mapSecuritySettingsToPb(settings), nil
}

func (h *SecurityHandler) ListSafeCommands(ctx context.Context, req *pb.Empty) (*pb.ListSafeCommandsResponse, error) {
	if h.securityRepo == nil {
		return nil, status.Error(codes.Internal, "security repository is not initialized")
	}

	commands, err := h.securityRepo.ListSafeCommands(ctx)
	if err != nil {
		return nil, ToStatus(err)
	}

	var pbCommands []*pb.SafeCommand
	for _, cmd := range commands {
		pbCommands = append(pbCommands, mapSafeCommandToPb(cmd))
	}

	return &pb.ListSafeCommandsResponse{
		Commands: pbCommands,
	}, nil
}

func (h *SecurityHandler) AddSafeCommand(ctx context.Context, req *pb.AddSafeCommandRequest) (*pb.SafeCommand, error) {
	if h.securityRepo == nil {
		return nil, status.Error(codes.Internal, "security repository is not initialized")
	}

	if err := domain.ValidateSafeCommandPattern(req.Pattern); err != nil {
		return nil, status.Error(codes.InvalidArgument, err.Error())
	}

	cmd, err := h.securityRepo.AddSafeCommand(ctx, req.Pattern)
	if err != nil {
		return nil, ToStatus(err)
	}

	return mapSafeCommandToPb(cmd), nil
}

func (h *SecurityHandler) DeleteSafeCommand(ctx context.Context, req *pb.DeleteSafeCommandRequest) (*pb.Empty, error) {
	if h.securityRepo == nil {
		return nil, status.Error(codes.Internal, "security repository is not initialized")
	}

	if err := h.securityRepo.DeleteSafeCommand(ctx, req.Id); err != nil {
		return nil, ToStatus(err)
	}

	return &pb.Empty{}, nil
}
