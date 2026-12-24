// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"path/filepath"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/google/uuid"
)

func TestLLMModelRepository(t *testing.T) {
	tempDir := t.TempDir()
	dbPath := filepath.Join(tempDir, "test_models.db")

	dbManager, err := NewDBManager(dbPath)
	if err != nil {
		t.Fatalf("failed to initialize db manager: %v", err)
	}
	defer dbManager.Close()

	providerRepo := NewLLMProviderRepository(dbManager.SQLDB(), nil)
	modelRepo := NewLLMModelRepository(dbManager.SQLDB())

	ctx := context.Background()

	// 1. Create a provider first
	providerID := uuid.New().String()
	provider := &domain.LLMProviderConfig{
		ID:       providerID,
		Provider: domain.ProviderGemini,
		APIKey:   "test-key",
		BaseURL:  "",
		IsActive: true,
	}
	if err := providerRepo.SaveProvider(ctx, provider); err != nil {
		t.Fatalf("failed to save provider: %v", err)
	}
	providerID = provider.ID

	// 2. Save models
	model1 := &domain.LLMModel{
		ID:          uuid.New().String(),
		ProviderID:  providerID,
		ModelName:   "gemini-2.0-flash",
		DisplayName: "Gemini 2.0 Flash",
		IsActive:    true,
	}
	model2 := &domain.LLMModel{
		ID:          uuid.New().String(),
		ProviderID:  providerID,
		ModelName:   "gemini-1.5-pro",
		DisplayName: "Gemini 1.5 Pro",
		IsActive:    false,
	}

	if err := modelRepo.SaveModel(ctx, model1); err != nil {
		t.Fatalf("failed to save model1: %v", err)
	}
	if err := modelRepo.SaveModel(ctx, model2); err != nil {
		t.Fatalf("failed to save model2: %v", err)
	}

	// 3. Get model by ID
	fetched, err := modelRepo.GetModel(ctx, model1.ID)
	if err != nil {
		t.Fatalf("failed to get model1: %v", err)
	}
	if fetched.ModelName != "gemini-2.0-flash" || !fetched.IsActive {
		t.Fatalf("unexpected model data: %+v", fetched)
	}

	// 4. List all models for provider
	allModels, err := modelRepo.ListModels(ctx, providerID)
	if err != nil {
		t.Fatalf("failed to list models: %v", err)
	}
	if len(allModels) != 2 {
		t.Fatalf("expected 2 models, got %d", len(allModels))
	}

	// 5. List active models
	activeModels, err := modelRepo.ListActiveModels(ctx)
	if err != nil {
		t.Fatalf("failed to list active models: %v", err)
	}
	if len(activeModels) != 1 || activeModels[0].ModelName != "gemini-2.0-flash" {
		t.Fatalf("expected 1 active model 'gemini-2.0-flash', got %+v", activeModels)
	}

	// 6. Toggle model active status
	if err := modelRepo.SetModelActive(ctx, model2.ID, true); err != nil {
		t.Fatalf("failed to toggle model active: %v", err)
	}
	activeModelsAfter, err := modelRepo.ListActiveModels(ctx)
	if err != nil {
		t.Fatalf("failed to list active models after toggle: %v", err)
	}
	if len(activeModelsAfter) != 2 {
		t.Fatalf("expected 2 active models after toggle, got %d", len(activeModelsAfter))
	}

	// 7. Delete model
	if err := modelRepo.DeleteModel(ctx, model1.ID); err != nil {
		t.Fatalf("failed to delete model: %v", err)
	}
	remainingModels, err := modelRepo.ListModels(ctx, providerID)
	if err != nil {
		t.Fatalf("failed to list remaining models: %v", err)
	}
	if len(remainingModels) != 1 {
		t.Fatalf("expected 1 remaining model, got %d", len(remainingModels))
	}
}
