// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc_test

import (
	"context"
	"strings"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/infrastructure/rpc"
	"github.com/devherik/jun-harness/infrastructure/rpc/pb"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

const (
	storedProviderID = "0b6f3c2e-5d1a-4c8e-9f7b-2a4d6e8c0b1f"
	storedAPIKey     = "AIzaSyTESTKEY-0123456789abcdefWXYZ"
	maskedStoredKey  = "••••••••WXYZ"
)

func newProviderRepoWithStoredKey() *mockProviderRepoWithData {
	return &mockProviderRepoWithData{providers: []*domain.LLMProviderConfig{
		{ID: storedProviderID, Provider: domain.ProviderGemini, APIKey: storedAPIKey, IsActive: true},
	}}
}

func lastSavedProvider(t *testing.T, repo *mockProviderRepoWithData) *domain.LLMProviderConfig {
	t.Helper()
	if len(repo.providers) < 2 {
		t.Fatalf("expected SaveProvider to be called, providers: %d", len(repo.providers))
	}
	return repo.providers[len(repo.providers)-1]
}

func TestLLMHandler_ListProvidersMasksAPIKey(t *testing.T) {
	handler := rpc.NewLLMHandler(newProviderRepoWithStoredKey(), nil)

	resp, err := handler.ListLLMProviders(context.Background(), &pb.Empty{})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if len(resp.Providers) != 1 {
		t.Fatalf("expected 1 provider, got %d", len(resp.Providers))
	}
	got := resp.Providers[0].ApiKey
	if strings.Contains(got, storedAPIKey) || strings.Contains(got, "AIza") {
		t.Fatalf("API key must not be returned in plaintext, got %q", got)
	}
	if got != maskedStoredKey {
		t.Errorf("expected masked key %q, got %q", maskedStoredKey, got)
	}
}

func TestLLMHandler_SaveProviderWithUnchangedMaskKeepsStoredKey(t *testing.T) {
	tests := []struct {
		name string
		id   string
	}{
		{name: "by provider id", id: storedProviderID},
		{name: "resolved by provider type", id: ""},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			repo := newProviderRepoWithStoredKey()
			handler := rpc.NewLLMHandler(repo, nil)

			_, err := handler.SaveLLMProvider(context.Background(), &pb.SaveLLMProviderRequest{
				Provider: &pb.LLMProviderConfig{Id: tt.id, Provider: "GEMINI", ApiKey: maskedStoredKey, IsActive: true},
			})
			if err != nil {
				t.Fatalf("unexpected error: %v", err)
			}

			saved := lastSavedProvider(t, repo)
			if saved.ID != storedProviderID {
				t.Errorf("expected provider id %q, got %q", storedProviderID, saved.ID)
			}
			if saved.APIKey != storedAPIKey {
				t.Errorf("expected stored key to be preserved, got %q", saved.APIKey)
			}
		})
	}
}

func TestLLMHandler_SaveProviderRejectsEditedMask(t *testing.T) {
	repo := newProviderRepoWithStoredKey()
	handler := rpc.NewLLMHandler(repo, nil)

	_, err := handler.SaveLLMProvider(context.Background(), &pb.SaveLLMProviderRequest{
		Provider: &pb.LLMProviderConfig{Id: storedProviderID, Provider: "GEMINI", ApiKey: maskedStoredKey + "x"},
	})
	if status.Code(err) != codes.InvalidArgument {
		t.Fatalf("expected InvalidArgument, got %v", err)
	}
	if len(repo.providers) != 1 {
		t.Errorf("expected nothing to be saved, got %d providers", len(repo.providers))
	}
}

func TestLLMHandler_SaveProviderWithNewKey(t *testing.T) {
	repo := newProviderRepoWithStoredKey()
	handler := rpc.NewLLMHandler(repo, nil)

	_, err := handler.SaveLLMProvider(context.Background(), &pb.SaveLLMProviderRequest{
		Provider: &pb.LLMProviderConfig{Id: storedProviderID, Provider: "GEMINI", ApiKey: "brand-new-key", IsActive: true},
	})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if saved := lastSavedProvider(t, repo); saved.APIKey != "brand-new-key" {
		t.Errorf("expected new key to be saved, got %q", saved.APIKey)
	}
}
