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

// LLMHandler handles gRPC requests for LLM providers and models.
type LLMHandler struct {
	providerRepo  usecase.LLMProviderRepository
	modelRepo     usecase.LLMModelRepository
	manageUseCase *usecase.ManageLLMUseCase
}

// NewLLMHandler creates a new LLMHandler instance, creating a default ManageLLMUseCase if not provided.
func NewLLMHandler(
	providerRepo usecase.LLMProviderRepository,
	modelRepo usecase.LLMModelRepository,
	manageUseCase ...*usecase.ManageLLMUseCase,
) *LLMHandler {
	var uc *usecase.ManageLLMUseCase
	if len(manageUseCase) > 0 && manageUseCase[0] != nil {
		uc = manageUseCase[0]
	} else if providerRepo != nil || modelRepo != nil {
		uc = usecase.NewManageLLMUseCase(providerRepo, modelRepo)
	}

	return &LLMHandler{
		providerRepo:  providerRepo,
		modelRepo:     modelRepo,
		manageUseCase: uc,
	}
}

// SaveLLMProvider registers or updates an LLM provider configuration via ManageLLMUseCase.
func (h *LLMHandler) SaveLLMProvider(ctx context.Context, req *pb.SaveLLMProviderRequest) (*pb.Empty, error) {
	if req.Provider == nil {
		return nil, status.Error(codes.InvalidArgument, "provider payload cannot be empty")
	}
	if h.manageUseCase == nil {
		return nil, status.Error(codes.Internal, "manage LLM use case is not initialized")
	}

	_, err := h.manageUseCase.SaveProvider(ctx, usecase.SaveProviderInput{
		ID:       req.Provider.Id,
		Provider: domain.LLMProvider(req.Provider.Provider),
		APIKey:   req.Provider.ApiKey,
		BaseURL:  req.Provider.BaseUrl,
		IsActive: req.Provider.IsActive,
	})
	if err != nil {
		return nil, ToStatus(err)
	}
	return &pb.Empty{}, nil
}

// ListLLMProviders retrieves all LLM provider configurations with masked keys.
func (h *LLMHandler) ListLLMProviders(ctx context.Context, req *pb.Empty) (*pb.ListLLMProvidersResponse, error) {
	if h.providerRepo == nil {
		return nil, status.Error(codes.Internal, "provider repository is not initialized")
	}

	providers, err := h.providerRepo.ListProviders(ctx)
	if err != nil {
		return nil, err
	}

	var pbProviders []*pb.LLMProviderConfig
	for _, p := range providers {
		pbProviders = append(pbProviders, mapProviderToPb(p))
	}
	return &pb.ListLLMProvidersResponse{
		Providers: pbProviders,
	}, nil
}

// DeleteLLMProvider deletes an LLM provider configuration.
func (h *LLMHandler) DeleteLLMProvider(ctx context.Context, req *pb.DeleteLLMProviderRequest) (*pb.Empty, error) {
	if h.manageUseCase == nil {
		return nil, status.Error(codes.Internal, "manage LLM use case is not initialized")
	}

	if err := h.manageUseCase.DeleteProvider(ctx, req.Id); err != nil {
		return nil, err
	}
	return &pb.Empty{}, nil
}

// SaveLLMModel registers or updates an LLM model configuration via ManageLLMUseCase.
func (h *LLMHandler) SaveLLMModel(ctx context.Context, req *pb.SaveLLMModelRequest) (*pb.Empty, error) {
	if req.Model == nil {
		return nil, status.Error(codes.InvalidArgument, "model payload cannot be empty")
	}
	if h.manageUseCase == nil {
		return nil, status.Error(codes.Internal, "manage LLM use case is not initialized")
	}

	_, err := h.manageUseCase.SaveModel(ctx, usecase.SaveModelInput{
		ID:          req.Model.Id,
		ProviderID:  req.Model.ProviderId,
		ModelName:   req.Model.ModelName,
		DisplayName: req.Model.DisplayName,
		IsActive:    req.Model.IsActive,
	})
	if err != nil {
		return nil, ToStatus(err)
	}
	return &pb.Empty{}, nil
}

// ListLLMModels retrieves LLM models based on provider filter or active status via ManageLLMUseCase.
func (h *LLMHandler) ListLLMModels(ctx context.Context, req *pb.ListLLMModelsRequest) (*pb.ListLLMModelsResponse, error) {
	if h.manageUseCase == nil {
		return nil, status.Error(codes.Internal, "manage LLM use case is not initialized")
	}

	models, err := h.manageUseCase.ListModels(ctx, req.ProviderId, req.ActiveOnly)
	if err != nil {
		return nil, ToStatus(err)
	}

	var pbModels []*pb.LLMModel
	for _, m := range models {
		pbModels = append(pbModels, mapModelToPb(m))
	}
	return &pb.ListLLMModelsResponse{
		Models: pbModels,
	}, nil
}

// DeleteLLMModel deletes an LLM model by ID.
func (h *LLMHandler) DeleteLLMModel(ctx context.Context, req *pb.DeleteLLMModelRequest) (*pb.Empty, error) {
	if h.manageUseCase == nil {
		return nil, status.Error(codes.Internal, "manage LLM use case is not initialized")
	}

	if err := h.manageUseCase.DeleteModel(ctx, req.Id); err != nil {
		return nil, err
	}
	return &pb.Empty{}, nil
}

// SetLLMModelActive toggles active status for an LLM model.
func (h *LLMHandler) SetLLMModelActive(ctx context.Context, req *pb.SetLLMModelActiveRequest) (*pb.Empty, error) {
	if h.manageUseCase == nil {
		return nil, status.Error(codes.Internal, "manage LLM use case is not initialized")
	}

	if err := h.manageUseCase.SetModelActive(ctx, req.Id, req.IsActive); err != nil {
		return nil, err
	}
	return &pb.Empty{}, nil
}

// --- Server gRPC Method Delegations ---

func (s *Server) SaveLLMProvider(ctx context.Context, req *pb.SaveLLMProviderRequest) (*pb.Empty, error) {
	return s.llm.SaveLLMProvider(ctx, req)
}

func (s *Server) ListLLMProviders(ctx context.Context, req *pb.Empty) (*pb.ListLLMProvidersResponse, error) {
	return s.llm.ListLLMProviders(ctx, req)
}

func (s *Server) DeleteLLMProvider(ctx context.Context, req *pb.DeleteLLMProviderRequest) (*pb.Empty, error) {
	return s.llm.DeleteLLMProvider(ctx, req)
}

func (s *Server) SaveLLMModel(ctx context.Context, req *pb.SaveLLMModelRequest) (*pb.Empty, error) {
	return s.llm.SaveLLMModel(ctx, req)
}

func (s *Server) ListLLMModels(ctx context.Context, req *pb.ListLLMModelsRequest) (*pb.ListLLMModelsResponse, error) {
	return s.llm.ListLLMModels(ctx, req)
}

func (s *Server) DeleteLLMModel(ctx context.Context, req *pb.DeleteLLMModelRequest) (*pb.Empty, error) {
	return s.llm.DeleteLLMModel(ctx, req)
}

func (s *Server) SetLLMModelActive(ctx context.Context, req *pb.SetLLMModelActiveRequest) (*pb.Empty, error) {
	return s.llm.SetLLMModelActive(ctx, req)
}
