// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite_test

import (
	"bytes"
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"encoding/base64"
	"encoding/hex"
	"log/slog"
	"strings"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/infrastructure/persistence/sqlite"
	"github.com/devherik/jun-harness/infrastructure/security"
)

const (
	masterKeyA = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
	masterKeyB = "fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210"
)

func openProviderDB(t *testing.T) *sqlite.DBManager {
	t.Helper()
	manager, err := sqlite.NewDBManager(":memory:")
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	t.Cleanup(func() { manager.Close() })
	return manager
}

func geminiProvider(t *testing.T, repo *sqlite.LLMProviderRepository) *domain.LLMProviderConfig {
	t.Helper()
	return providerOf(t, repo, domain.ProviderGemini)
}

func providerOf(t *testing.T, repo *sqlite.LLMProviderRepository, kind domain.LLMProvider) *domain.LLMProviderConfig {
	t.Helper()
	providers, err := repo.ListProviders(context.Background())
	if err != nil {
		t.Fatalf("list: %v", err)
	}
	for _, p := range providers {
		if p.Provider == kind {
			return p
		}
	}
	t.Fatalf("no %s provider", kind)
	return nil
}

// sealLegacyV1 produces a ciphertext in the pre-AAD v1 format (base64(nonce||seal), no prefix,
// no AAD) under the given hex master key, as written by releases before IMP-14.
func sealLegacyV1(t *testing.T, hexKey, plain string) string {
	t.Helper()
	key, err := hex.DecodeString(hexKey)
	if err != nil {
		t.Fatalf("decode key: %v", err)
	}
	block, err := aes.NewCipher(key)
	if err != nil {
		t.Fatalf("cipher: %v", err)
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		t.Fatalf("gcm: %v", err)
	}
	nonce := make([]byte, gcm.NonceSize())
	if _, err := rand.Read(nonce); err != nil {
		t.Fatalf("nonce: %v", err)
	}
	return base64.StdEncoding.EncodeToString(gcm.Seal(nonce, nonce, []byte(plain), nil))
}

// captureLogs redirects the default slog logger into a buffer for the duration of the test.
func captureLogs(t *testing.T) *bytes.Buffer {
	t.Helper()
	var buf bytes.Buffer
	prev := slog.Default()
	slog.SetDefault(slog.New(slog.NewTextHandler(&buf, nil)))
	t.Cleanup(func() { slog.SetDefault(prev) })
	return &buf
}

func TestLLMProviderRepository_CiphertextCopiedFromAnotherRowFailsClosed(t *testing.T) {
	manager := openProviderDB(t)
	enc, _ := security.NewAESSecretEncryptorFromKey(masterKeyA)
	repo := sqlite.NewLLMProviderRepository(manager.SQLDB(), enc)
	ctx := context.Background()

	for kind, key := range map[domain.LLMProvider]string{
		domain.ProviderGemini: "AIzaSyGEMINI-key-000000000000000000000",
		domain.ProviderOpenAI: "sk-openai-key-0000000000000000000000",
	} {
		if err := repo.SaveProvider(ctx, &domain.LLMProviderConfig{Provider: kind, APIKey: key}); err != nil {
			t.Fatalf("save %s: %v", kind, err)
		}
	}

	// Someone with write access to the DB copies Gemini's ciphertext into the OpenAI row.
	if _, err := manager.SQLDB().ExecContext(ctx, `UPDATE llm_providers
		SET api_key = (SELECT api_key FROM llm_providers WHERE provider = 'GEMINI')
		WHERE provider = 'OPENAI'`); err != nil {
		t.Fatalf("swap ciphertext: %v", err)
	}
	logs := captureLogs(t)

	if got := providerOf(t, repo, domain.ProviderOpenAI).APIKey; got != "" {
		t.Errorf("a ciphertext from another row must not decrypt, got %q", got)
	}
	if !strings.Contains(logs.String(), "cannot be decrypted") {
		t.Errorf("expected the rejected key to be logged, got logs %q", logs.String())
	}
	if got := geminiProvider(t, repo).APIKey; got != "AIzaSyGEMINI-key-000000000000000000000" {
		t.Errorf("the source row must still decrypt, got %q", got)
	}
}

func TestLLMProviderRepository_LegacyV1CiphertextStillDecrypts(t *testing.T) {
	manager := openProviderDB(t)
	enc, _ := security.NewAESSecretEncryptorFromKey(masterKeyA)
	ctx := context.Background()

	if _, err := manager.SQLDB().ExecContext(ctx, `UPDATE llm_providers SET api_key = ? WHERE provider = 'GEMINI'`,
		sealLegacyV1(t, masterKeyA, "AIzaSyLEGACY-v1-000000000000000000000")); err != nil {
		t.Fatalf("seed v1 key: %v", err)
	}

	got := geminiProvider(t, sqlite.NewLLMProviderRepository(manager.SQLDB(), enc))
	if got.APIKey != "AIzaSyLEGACY-v1-000000000000000000000" {
		t.Errorf("expected the legacy v1 key to decrypt, got %q", got.APIKey)
	}
}

func TestLLMProviderRepository_UndecryptableKeyIsNotReturnedAsTheKey(t *testing.T) {
	manager := openProviderDB(t)
	encA, _ := security.NewAESSecretEncryptorFromKey(masterKeyA)
	encB, _ := security.NewAESSecretEncryptorFromKey(masterKeyB)
	ctx := context.Background()

	if err := sqlite.NewLLMProviderRepository(manager.SQLDB(), encA).SaveProvider(ctx, &domain.LLMProviderConfig{
		Provider: domain.ProviderGemini, APIKey: "AIzaSyREAL-key-0000000000000000000000", IsActive: true,
	}); err != nil {
		t.Fatalf("save: %v", err)
	}

	// The master key changed (file lost/replaced): the stored ciphertext used to come back as the
	// "API key" and be sent to Gemini, failing with a confusing 401.
	got := geminiProvider(t, sqlite.NewLLMProviderRepository(manager.SQLDB(), encB))
	if got.APIKey != "" {
		t.Errorf("expected an empty key when it cannot be decrypted, got %q", got.APIKey)
	}
}

func TestLLMProviderRepository_LegacyPlaintextKeyStillWorks(t *testing.T) {
	manager := openProviderDB(t)
	enc, _ := security.NewAESSecretEncryptorFromKey(masterKeyA)
	ctx := context.Background()

	// Written before encryption existed.
	if _, err := manager.SQLDB().ExecContext(ctx,
		`UPDATE llm_providers SET api_key = ? WHERE provider = 'GEMINI'`, "AIzaSyLEGACY-plain-000000000000000000"); err != nil {
		t.Fatalf("seed legacy key: %v", err)
	}

	got := geminiProvider(t, sqlite.NewLLMProviderRepository(manager.SQLDB(), enc))
	if got.APIKey != "AIzaSyLEGACY-plain-000000000000000000" {
		t.Errorf("expected the legacy plaintext key, got %q", got.APIKey)
	}
}

func TestLLMProviderRepository_FailedSaveKeepsTheActiveProvider(t *testing.T) {
	manager := openProviderDB(t)
	repo := sqlite.NewLLMProviderRepository(manager.SQLDB(), nil)
	ctx := context.Background()

	if err := repo.SaveProvider(ctx, &domain.LLMProviderConfig{Provider: domain.ProviderGemini, APIKey: "k", IsActive: true}); err != nil {
		t.Fatalf("save: %v", err)
	}

	// Rejected by the provider CHECK constraint, after the "deactivate all" step.
	err := repo.SaveProvider(ctx, &domain.LLMProviderConfig{Provider: "BOGUS", APIKey: "k", IsActive: true})
	if err == nil || !strings.Contains(err.Error(), "failed to save") {
		t.Fatalf("expected the save to fail, got %v", err)
	}

	active, err := repo.GetActiveProvider(ctx)
	if err != nil || active.Provider != domain.ProviderGemini {
		t.Fatalf("a failed save must not leave the app without an active provider, got %v / %v", active, err)
	}
}
