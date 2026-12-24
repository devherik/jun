// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
)

const (
	testProviderUUID = "0b6f3c2e-5d1a-4c8e-9f7b-2a4d6e8c0b1f"
	testRawAPIKey    = "AIzaSyTESTKEY-0123456789abcdefWXYZ"
	testMaskedKey    = "••••••••WXYZ"
)

func setupLLMRepos() (*MockLLMProviderRepository, *MockLLMModelRepository) {
	providerRepo := NewMockLLMProviderRepository()
	modelRepo := NewMockLLMModelRepository()

	_ = providerRepo.SaveProvider(context.Background(), &domain.LLMProviderConfig{
		ID:       testProviderUUID,
		Provider: domain.ProviderGemini,
		APIKey:   testRawAPIKey,
		IsActive: true,
	})

	return providerRepo, modelRepo
}

func TestManageLLMUseCase_SaveProvider(t *testing.T) {
	ctx := context.Background()

	t.Run("successfully saves new provider with generated UUID", func(t *testing.T) {
		providerRepo, modelRepo := setupLLMRepos()
		uc := usecase.NewManageLLMUseCase(providerRepo, modelRepo)

		p, err := uc.SaveProvider(ctx, usecase.SaveProviderInput{
			Provider: domain.ProviderOllama,
			BaseURL:  "http://localhost:11434",
			IsActive: true,
		})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if p.ID == "" || len(p.ID) != 36 {
			t.Errorf("expected generated UUID v4, got %q", p.ID)
		}
		if p.Provider != domain.ProviderOllama {
			t.Errorf("expected provider OLLAMA, got %s", p.Provider)
		}
	})

	t.Run("preserves stored key when user submits unchanged masked key", func(t *testing.T) {
		providerRepo, modelRepo := setupLLMRepos()
		uc := usecase.NewManageLLMUseCase(providerRepo, modelRepo)

		p, err := uc.SaveProvider(ctx, usecase.SaveProviderInput{
			ID:       testProviderUUID,
			Provider: domain.ProviderGemini,
			APIKey:   testMaskedKey,
			IsActive: true,
		})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if p.APIKey != testRawAPIKey {
			t.Errorf("expected stored raw API key to be preserved, got %q", p.APIKey)
		}
	})

	t.Run("resolves provider by type and preserves stored key when ID is empty", func(t *testing.T) {
		providerRepo, modelRepo := setupLLMRepos()
		uc := usecase.NewManageLLMUseCase(providerRepo, modelRepo)

		p, err := uc.SaveProvider(ctx, usecase.SaveProviderInput{
			ID:       "",
			Provider: domain.ProviderGemini,
			APIKey:   testMaskedKey,
			IsActive: true,
		})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if p.ID != testProviderUUID {
			t.Errorf("expected resolved UUID %q, got %q", testProviderUUID, p.ID)
		}
		if p.APIKey != testRawAPIKey {
			t.Errorf("expected stored key to be preserved, got %q", p.APIKey)
		}
	})

	t.Run("rejects edited or unrecognized mask", func(t *testing.T) {
		providerRepo, modelRepo := setupLLMRepos()
		uc := usecase.NewManageLLMUseCase(providerRepo, modelRepo)

		_, err := uc.SaveProvider(ctx, usecase.SaveProviderInput{
			ID:       testProviderUUID,
			Provider: domain.ProviderGemini,
			APIKey:   testMaskedKey + "corrupted",
			IsActive: true,
		})
		if !errors.Is(err, domain.ErrInvalidMaskedKey) {
			t.Fatalf("expected ErrInvalidMaskedKey, got %v", err)
		}
	})

	t.Run("rejects masked key if provider does not exist", func(t *testing.T) {
		providerRepo, modelRepo := setupLLMRepos()
		uc := usecase.NewManageLLMUseCase(providerRepo, modelRepo)

		_, err := uc.SaveProvider(ctx, usecase.SaveProviderInput{
			ID:       "11111111-2222-3333-4444-555555555555",
			Provider: domain.ProviderAnthropic,
			APIKey:   "••••••••1234",
			IsActive: true,
		})
		if !errors.Is(err, domain.ErrProviderNotFound) {
			t.Fatalf("expected ErrProviderNotFound, got %v", err)
		}
	})
}

func TestManageLLMUseCase_SaveModel(t *testing.T) {
	ctx := context.Background()

	t.Run("successfully saves model with valid provider UUID", func(t *testing.T) {
		providerRepo, modelRepo := setupLLMRepos()
		uc := usecase.NewManageLLMUseCase(providerRepo, modelRepo)

		m, err := uc.SaveModel(ctx, usecase.SaveModelInput{
			ProviderID:  testProviderUUID,
			ModelName:   "gemini-2.0-flash",
			DisplayName: "Gemini 2.0 Flash",
			IsActive:    true,
		})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if m.ID == "" || len(m.ID) != 36 {
			t.Errorf("expected valid model UUID, got %q", m.ID)
		}
		if m.ProviderID != testProviderUUID {
			t.Errorf("expected provider ID %q, got %q", testProviderUUID, m.ProviderID)
		}
	})

	t.Run("resolves provider slug to existing provider UUID", func(t *testing.T) {
		providerRepo, modelRepo := setupLLMRepos()
		uc := usecase.NewManageLLMUseCase(providerRepo, modelRepo)

		m, err := uc.SaveModel(ctx, usecase.SaveModelInput{
			ProviderID:  "GEMINI",
			ModelName:   "gemini-2.5-pro",
			DisplayName: "Gemini 2.5 Pro",
			IsActive:    true,
		})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if m.ProviderID != testProviderUUID {
			t.Errorf("expected resolved UUID %q, got %q", testProviderUUID, m.ProviderID)
		}
	})

	t.Run("fails closed with ErrProviderNotFound for unknown provider without falling back silently", func(t *testing.T) {
		providerRepo, modelRepo := setupLLMRepos()
		uc := usecase.NewManageLLMUseCase(providerRepo, modelRepo)

		_, err := uc.SaveModel(ctx, usecase.SaveModelInput{
			ProviderID:  "non-existent-provider",
			ModelName:   "custom-model",
			DisplayName: "Custom Model",
			IsActive:    true,
		})
		if !errors.Is(err, domain.ErrProviderNotFound) {
			t.Fatalf("expected ErrProviderNotFound (no silent fallback), got %v", err)
		}
	})

	t.Run("validates model name is not empty", func(t *testing.T) {
		providerRepo, modelRepo := setupLLMRepos()
		uc := usecase.NewManageLLMUseCase(providerRepo, modelRepo)

		_, err := uc.SaveModel(ctx, usecase.SaveModelInput{
			ProviderID:  testProviderUUID,
			ModelName:   "  ",
			DisplayName: "Empty",
			IsActive:    true,
		})
		if err == nil {
			t.Fatal("expected error for empty model name, got nil")
		}
	})
}
