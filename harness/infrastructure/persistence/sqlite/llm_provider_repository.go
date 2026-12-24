// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"log/slog"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
)

// LLMProviderRepository implements the usecase.LLMProviderRepository interface using SQLite.
type LLMProviderRepository struct {
	db        *sql.DB
	encryptor usecase.SecretEncryptor
}

// NewLLMProviderRepository creates a new LLMProviderRepository with optional secret encryption.
func NewLLMProviderRepository(db *sql.DB, encryptor usecase.SecretEncryptor) *LLMProviderRepository {
	return &LLMProviderRepository{
		db:        db,
		encryptor: encryptor,
	}
}

// SaveProvider inserts or updates an LLM provider config. If is_active is true, it deactivates all other configs.
//
// The deactivate-others and upsert steps run in one transaction: run separately, a failed upsert
// left no active provider at all.
func (r *LLMProviderRepository) SaveProvider(ctx context.Context, provider *domain.LLMProviderConfig) error {
	tx, err := r.db.BeginTx(ctx, nil)
	if err != nil {
		return fmt.Errorf("failed to begin provider save: %w", err)
	}
	defer func() { _ = tx.Rollback() }()

	if provider.IsActive {
		deactivateQuery := `UPDATE llm_providers SET is_active = 0;`
		if _, err := tx.ExecContext(ctx, deactivateQuery); err != nil {
			return fmt.Errorf("failed to deactivate other LLM providers: %w", err)
		}
	}

	// 1. Ensure singleton per provider type: Reuse existing ID if one exists for this provider
	var existingID, existingKey string
	err = tx.QueryRowContext(ctx, `SELECT id, api_key FROM llm_providers WHERE provider = ? OR id = ? LIMIT 1`, string(provider.Provider), provider.ID).Scan(&existingID, &existingKey)
	if err == nil && existingID != "" {
		provider.ID = existingID
	}

	apiKeyToStore := provider.APIKey
	// #nosec G101 -- checking placeholder dummy template tokens, not hardcoded credentials
	if apiKeyToStore == "" || apiKeyToStore == "YOUR_GEMINI_API_KEY_HERE" || apiKeyToStore == "YOUR_OPENAI_API_KEY_HERE" || apiKeyToStore == "YOUR_ANTHROPIC_API_KEY_HERE" {
		if existingKey != "" {
			apiKeyToStore = existingKey
		} else if r.encryptor != nil && apiKeyToStore != "" {
			encrypted, err := r.encryptor.Encrypt(apiKeyToStore, llmProviderAAD(provider.ID))
			if err == nil {
				apiKeyToStore = encrypted
			}
		}
	} else if r.encryptor != nil {
		encrypted, err := r.encryptor.Encrypt(apiKeyToStore, llmProviderAAD(provider.ID))
		if err != nil {
			return fmt.Errorf("failed to encrypt provider API key: %w", err)
		}
		apiKeyToStore = encrypted
	}

	query := `
INSERT INTO llm_providers (id, provider, api_key, base_url, is_active)
VALUES (?, ?, ?, ?, ?)
ON CONFLICT(id) DO UPDATE SET
	provider = excluded.provider,
	api_key = excluded.api_key,
	base_url = excluded.base_url,
	is_active = excluded.is_active;
`
	activeVal := 0
	if provider.IsActive {
		activeVal = 1
	}

	_, err = tx.ExecContext(ctx, query, provider.ID, string(provider.Provider), apiKeyToStore, provider.BaseURL, activeVal)
	if err != nil {
		return fmt.Errorf("failed to save LLM provider config: %w", err)
	}
	if err := tx.Commit(); err != nil {
		return fmt.Errorf("failed to commit LLM provider config: %w", err)
	}
	return nil
}

// llmProviderAAD binds an encrypted API key to its provider row, so a ciphertext copied into
// another row fails to decrypt.
func llmProviderAAD(providerID string) string {
	return "llm_provider:" + providerID
}

// decryptAPIKey returns the plaintext key. A value that is not in the encrypted format is a key
// stored before encryption existed and is returned as is; a well-formed ciphertext that cannot be
// decrypted (master key changed or lost) yields an empty key instead of the ciphertext, which used
// to be sent to the provider as the "API key" and fail with a confusing 401.
func (r *LLMProviderRepository) decryptAPIKey(providerID, stored string) string {
	if r.encryptor == nil || stored == "" {
		return stored
	}
	plain, err := r.encryptor.Decrypt(stored, llmProviderAAD(providerID))
	switch {
	case err == nil:
		return plain
	case errors.Is(err, usecase.ErrSecretNotEncrypted):
		return stored
	default:
		slog.Error("stored LLM provider API key cannot be decrypted (was the master key changed?); re-enter the key",
			"provider_id", providerID, "err", err)
		return ""
	}
}

// GetProvider retrieves a provider config by its ID.
func (r *LLMProviderRepository) GetProvider(ctx context.Context, id string) (*domain.LLMProviderConfig, error) {
	query := `
SELECT id, provider, api_key, base_url, is_active
FROM llm_providers
WHERE id = ?;
`
	row := r.db.QueryRowContext(ctx, query, id)
	var config domain.LLMProviderConfig
	var providerStr string
	var activeVal int
	err := row.Scan(&config.ID, &providerStr, &config.APIKey, &config.BaseURL, &activeVal)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, errors.New("provider config not found")
		}
		return nil, fmt.Errorf("failed to get LLM provider config: %w", err)
	}
	config.Provider = domain.LLMProvider(providerStr)
	config.IsActive = (activeVal == 1)

	config.APIKey = r.decryptAPIKey(config.ID, config.APIKey)

	return &config, nil
}

// GetActiveProvider retrieves the currently active LLM provider configuration.
func (r *LLMProviderRepository) GetActiveProvider(ctx context.Context) (*domain.LLMProviderConfig, error) {
	query := `
SELECT id, provider, api_key, base_url, is_active
FROM llm_providers
WHERE is_active = 1
LIMIT 1;
`
	row := r.db.QueryRowContext(ctx, query)
	var config domain.LLMProviderConfig
	var providerStr string
	var activeVal int
	err := row.Scan(&config.ID, &providerStr, &config.APIKey, &config.BaseURL, &activeVal)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, errors.New("no active provider config found")
		}
		return nil, fmt.Errorf("failed to get active provider: %w", err)
	}
	config.Provider = domain.LLMProvider(providerStr)
	config.IsActive = (activeVal == 1)

	config.APIKey = r.decryptAPIKey(config.ID, config.APIKey)

	return &config, nil
}

// ListProviders lists all LLM provider configs in the database.
func (r *LLMProviderRepository) ListProviders(ctx context.Context) ([]*domain.LLMProviderConfig, error) {
	query := `
SELECT id, provider, api_key, base_url, is_active
FROM llm_providers;
`
	rows, err := r.db.QueryContext(ctx, query)
	if err != nil {
		return nil, fmt.Errorf("failed to list LLM providers: %w", err)
	}
	defer rows.Close()

	var providers []*domain.LLMProviderConfig
	for rows.Next() {
		var config domain.LLMProviderConfig
		var providerStr string
		var activeVal int
		if err := rows.Scan(&config.ID, &providerStr, &config.APIKey, &config.BaseURL, &activeVal); err != nil {
			return nil, fmt.Errorf("failed to scan LLM provider: %w", err)
		}
		config.Provider = domain.LLMProvider(providerStr)
		config.IsActive = (activeVal == 1)

		config.APIKey = r.decryptAPIKey(config.ID, config.APIKey)

		providers = append(providers, &config)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error during LLM providers rows scan: %w", err)
	}
	return providers, nil
}

// DeleteProvider deletes an LLM config.
func (r *LLMProviderRepository) DeleteProvider(ctx context.Context, id string) error {
	query := `
DELETE FROM llm_providers
WHERE id = ?;
`
	res, err := r.db.ExecContext(ctx, query, id)
	if err != nil {
		return fmt.Errorf("failed to delete LLM provider: %w", err)
	}
	rowsAffected, err := res.RowsAffected()
	if err != nil {
		return fmt.Errorf("failed to check rows affected: %w", err)
	}
	if rowsAffected == 0 {
		return errors.New("provider config not found")
	}
	return nil
}
