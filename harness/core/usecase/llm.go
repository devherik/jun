// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"io"
	"strings"

	"github.com/devherik/jun/harness/core/domain"
)

const apiKeyMaskChar = "•"

// MaskAPIKey hides a stored API key before crossing boundaries, keeping only the last
// four characters of keys with length >= 16.
func MaskAPIKey(key string) string {
	if key == "" {
		return ""
	}
	mask := strings.Repeat(apiKeyMaskChar, 8)
	if len(key) >= 16 {
		return mask + key[len(key)-4:]
	}
	return mask
}

// SaveProviderInput encapsulates provider creation or modification arguments.
type SaveProviderInput struct {
	ID       string
	Provider domain.LLMProvider
	APIKey   string
	BaseURL  string
	IsActive bool
}

// SaveModelInput encapsulates model creation or modification arguments.
type SaveModelInput struct {
	ID          string
	ProviderID  string
	ModelName   string
	DisplayName string
	IsActive    bool
}

// ManageLLMUseCase coordinates provider credential handling, model registration, and provider resolution.
type ManageLLMUseCase struct {
	providerRepo LLMProviderRepository
	modelRepo    LLMModelRepository
}

// NewManageLLMUseCase constructs a ManageLLMUseCase with required provider and model repositories.
func NewManageLLMUseCase(providerRepo LLMProviderRepository, modelRepo LLMModelRepository) *ManageLLMUseCase {
	return &ManageLLMUseCase{
		providerRepo: providerRepo,
		modelRepo:    modelRepo,
	}
}

// SaveProvider validates provider details, manages key masking reconciliation, and persists the configuration.
func (uc *ManageLLMUseCase) SaveProvider(ctx context.Context, input SaveProviderInput) (*domain.LLMProviderConfig, error) {
	if uc.providerRepo == nil {
		return nil, errors.New("provider repository is not initialized")
	}

	apiKey := input.APIKey
	isMasked := strings.Contains(apiKey, apiKeyMaskChar)
	providerID := strings.TrimSpace(input.ID)

	existingProviders, err := uc.providerRepo.ListProviders(ctx)
	if err != nil {
		existingProviders = nil
	}

	// Resolve provider ID by enum if ID is missing or not a 36-char UUID
	if len(providerID) != 36 {
		for _, ep := range existingProviders {
			if ep.Provider == input.Provider {
				providerID = ep.ID
				break
			}
		}
	}

	// If the key is masked, reconcile against stored key
	if isMasked {
		var matchedStoredKey string
		for _, ep := range existingProviders {
			if ep.ID == providerID && apiKey == MaskAPIKey(ep.APIKey) {
				matchedStoredKey = ep.APIKey
				break
			}
		}

		if matchedStoredKey == "" {
			// Check if provider even exists
			foundProvider := false
			for _, ep := range existingProviders {
				if ep.ID == providerID {
					foundProvider = true
					break
				}
			}
			if !foundProvider {
				return nil, domain.ErrProviderNotFound
			}
			return nil, domain.ErrInvalidMaskedKey
		}

		apiKey = matchedStoredKey
	}

	if providerID == "" {
		providerID = generateLLMUUID()
	}

	provider := &domain.LLMProviderConfig{
		ID:       providerID,
		Provider: input.Provider,
		APIKey:   apiKey,
		BaseURL:  input.BaseURL,
		IsActive: input.IsActive,
	}

	if err := uc.providerRepo.SaveProvider(ctx, provider); err != nil {
		return nil, fmt.Errorf("failed to save provider: %w", err)
	}

	return provider, nil
}

// ResolveProviderID resolves a provider ID, provider type name, or provider slug to a real provider UUID.
// It fails closed and returns domain.ErrProviderNotFound when providers exist but none match (no silent fallback).
func (uc *ManageLLMUseCase) ResolveProviderID(ctx context.Context, providerID string) (string, error) {
	if uc.providerRepo == nil {
		return "", errors.New("provider repository is not initialized")
	}
	cleanInput := strings.TrimSpace(providerID)
	if cleanInput == "" {
		return "", domain.ErrProviderNotFound
	}

	providers, err := uc.providerRepo.ListProviders(ctx)
	if err != nil {
		return "", err
	}
	if len(providers) == 0 {
		return cleanInput, nil
	}

	// 1. Direct UUID match
	for _, p := range providers {
		if p.ID == cleanInput {
			return p.ID, nil
		}
	}

	// 2. Match by provider enum name or "provider-xyz" / "prov-xyz" slug
	cleanSlug := strings.ToLower(cleanInput)
	cleanSlug = strings.TrimPrefix(cleanSlug, "provider-")
	cleanSlug = strings.TrimPrefix(cleanSlug, "prov-")
	for _, p := range providers {
		if strings.EqualFold(string(p.Provider), cleanInput) ||
			strings.EqualFold(string(p.Provider), cleanSlug) {
			return p.ID, nil
		}
	}

	return "", fmt.Errorf("%w: %q", domain.ErrProviderNotFound, cleanInput)
}

// SaveModel validates and registers a model under its resolved provider.
func (uc *ManageLLMUseCase) SaveModel(ctx context.Context, input SaveModelInput) (*domain.LLMModel, error) {
	if uc.modelRepo == nil {
		return nil, errors.New("model repository is not initialized")
	}
	if strings.TrimSpace(input.ModelName) == "" {
		return nil, errors.New("model_name cannot be empty")
	}

	providerID, err := uc.ResolveProviderID(ctx, input.ProviderID)
	if err != nil {
		return nil, err
	}

	modelID := strings.TrimSpace(input.ID)
	if modelID == "" {
		modelID = generateLLMUUID()
	}

	displayName := strings.TrimSpace(input.DisplayName)
	if displayName == "" {
		displayName = input.ModelName
	}

	model := &domain.LLMModel{
		ID:          modelID,
		ProviderID:  providerID,
		ModelName:   strings.TrimSpace(input.ModelName),
		DisplayName: displayName,
		IsActive:    input.IsActive,
	}

	if err := uc.modelRepo.SaveModel(ctx, model); err != nil {
		return nil, fmt.Errorf("failed to save model: %w", err)
	}

	return model, nil
}

// ListModels retrieves models, optionally filtered by provider or active status.
func (uc *ManageLLMUseCase) ListModels(ctx context.Context, providerID string, activeOnly bool) ([]*domain.LLMModel, error) {
	if uc.modelRepo == nil {
		return nil, errors.New("model repository is not initialized")
	}

	if activeOnly {
		return uc.modelRepo.ListActiveModels(ctx)
	}

	if strings.TrimSpace(providerID) != "" {
		resolvedID, err := uc.ResolveProviderID(ctx, providerID)
		if err != nil {
			return nil, err
		}
		return uc.modelRepo.ListModels(ctx, resolvedID)
	}

	return uc.modelRepo.ListModels(ctx, "")
}

// DeleteProvider deletes an LLM provider by ID.
func (uc *ManageLLMUseCase) DeleteProvider(ctx context.Context, id string) error {
	if uc.providerRepo == nil {
		return errors.New("provider repository is not initialized")
	}
	return uc.providerRepo.DeleteProvider(ctx, id)
}

// DeleteModel deletes an LLM model by ID.
func (uc *ManageLLMUseCase) DeleteModel(ctx context.Context, id string) error {
	if uc.modelRepo == nil {
		return errors.New("model repository is not initialized")
	}
	return uc.modelRepo.DeleteModel(ctx, id)
}

// SetModelActive updates active status for an LLM model.
func (uc *ManageLLMUseCase) SetModelActive(ctx context.Context, id string, isActive bool) error {
	if uc.modelRepo == nil {
		return errors.New("model repository is not initialized")
	}
	return uc.modelRepo.SetModelActive(ctx, id, isActive)
}

func generateLLMUUID() string {
	var uuid [16]byte
	_, _ = io.ReadFull(rand.Reader, uuid[:])
	uuid[6] = (uuid[6] & 0x0f) | 0x40
	uuid[8] = (uuid[8] & 0x3f) | 0x80
	return fmt.Sprintf("%08x-%04x-%04x-%04x-%012x",
		uuid[0:4], uuid[4:6], uuid[6:8], uuid[8:10], uuid[10:16])
}
