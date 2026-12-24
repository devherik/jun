// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"database/sql"
	"errors"
	"fmt"

	"github.com/devherik/jun/harness/core/domain"
)

// LLMModelRepository implements usecase.LLMModelRepository using raw parameterized SQLite queries.
type LLMModelRepository struct {
	db *sql.DB
}

// NewLLMModelRepository creates a new LLMModelRepository.
func NewLLMModelRepository(db *sql.DB) *LLMModelRepository {
	return &LLMModelRepository{db: db}
}

// SaveModel inserts or updates an LLM model configuration.
func (r *LLMModelRepository) SaveModel(ctx context.Context, model *domain.LLMModel) error {
	// Reuse existing ID if a model with the same name already exists for this provider
	var existingID string
	err := r.db.QueryRowContext(ctx, `SELECT id FROM llm_models WHERE (provider_id = ? AND model_name = ?) OR id = ? LIMIT 1`, model.ProviderID, model.ModelName, model.ID).Scan(&existingID)
	if err == nil && existingID != "" {
		model.ID = existingID
	}

	query := `
INSERT INTO llm_models (id, provider_id, model_name, display_name, is_active)
VALUES (?, ?, ?, ?, ?)
ON CONFLICT(id) DO UPDATE SET
	provider_id = excluded.provider_id,
	model_name = excluded.model_name,
	display_name = excluded.display_name,
	is_active = excluded.is_active;
`
	activeVal := 0
	if model.IsActive {
		activeVal = 1
	}

	_, err = r.db.ExecContext(ctx, query, model.ID, model.ProviderID, model.ModelName, model.DisplayName, activeVal)
	if err != nil {
		return fmt.Errorf("failed to save LLM model: %w", err)
	}
	return nil
}

// GetModel retrieves an LLM model by its ID.
func (r *LLMModelRepository) GetModel(ctx context.Context, id string) (*domain.LLMModel, error) {
	query := `
SELECT id, provider_id, model_name, display_name, is_active, created_at
FROM llm_models
WHERE id = ?;
`
	row := r.db.QueryRowContext(ctx, query, id)
	var model domain.LLMModel
	var activeVal int
	err := row.Scan(&model.ID, &model.ProviderID, &model.ModelName, &model.DisplayName, &activeVal, &model.CreatedAt)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, errors.New("model not found")
		}
		return nil, fmt.Errorf("failed to get LLM model: %w", err)
	}
	model.IsActive = (activeVal == 1)
	return &model, nil
}

// ListModels lists all models for a specific provider, or all models if providerID is empty.
func (r *LLMModelRepository) ListModels(ctx context.Context, providerID string) ([]*domain.LLMModel, error) {
	var rows *sql.Rows
	var err error

	if providerID != "" {
		query := `
SELECT id, provider_id, model_name, display_name, is_active, created_at
FROM llm_models
WHERE provider_id = ?
ORDER BY created_at ASC;
`
		rows, err = r.db.QueryContext(ctx, query, providerID)
	} else {
		query := `
SELECT id, provider_id, model_name, display_name, is_active, created_at
FROM llm_models
ORDER BY created_at ASC;
`
		rows, err = r.db.QueryContext(ctx, query)
	}

	if err != nil {
		return nil, fmt.Errorf("failed to list LLM models: %w", err)
	}
	defer rows.Close()

	var models []*domain.LLMModel
	for rows.Next() {
		var m domain.LLMModel
		var activeVal int
		if err := rows.Scan(&m.ID, &m.ProviderID, &m.ModelName, &m.DisplayName, &activeVal, &m.CreatedAt); err != nil {
			return nil, fmt.Errorf("failed to scan LLM model: %w", err)
		}
		m.IsActive = (activeVal == 1)
		models = append(models, &m)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error during LLM models scan: %w", err)
	}
	return models, nil
}

// ListActiveModels retrieves all currently active models.
func (r *LLMModelRepository) ListActiveModels(ctx context.Context) ([]*domain.LLMModel, error) {
	query := `
SELECT id, provider_id, model_name, display_name, is_active, created_at
FROM llm_models
WHERE is_active = 1
ORDER BY created_at ASC;
`
	rows, err := r.db.QueryContext(ctx, query)
	if err != nil {
		return nil, fmt.Errorf("failed to list active LLM models: %w", err)
	}
	defer rows.Close()

	var models []*domain.LLMModel
	for rows.Next() {
		var m domain.LLMModel
		var activeVal int
		if err := rows.Scan(&m.ID, &m.ProviderID, &m.ModelName, &m.DisplayName, &activeVal, &m.CreatedAt); err != nil {
			return nil, fmt.Errorf("failed to scan active LLM model: %w", err)
		}
		m.IsActive = (activeVal == 1)
		models = append(models, &m)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error during active LLM models scan: %w", err)
	}
	return models, nil
}

// DeleteModel deletes an LLM model by ID.
func (r *LLMModelRepository) DeleteModel(ctx context.Context, id string) error {
	query := `
DELETE FROM llm_models
WHERE id = ?;
`
	res, err := r.db.ExecContext(ctx, query, id)
	if err != nil {
		return fmt.Errorf("failed to delete LLM model: %w", err)
	}
	rowsAffected, err := res.RowsAffected()
	if err != nil {
		return fmt.Errorf("failed to check rows affected: %w", err)
	}
	if rowsAffected == 0 {
		return errors.New("model not found")
	}
	return nil
}

// SetModelActive updates the is_active status of an LLM model.
func (r *LLMModelRepository) SetModelActive(ctx context.Context, id string, isActive bool) error {
	query := `
UPDATE llm_models
SET is_active = ?
WHERE id = ?;
`
	activeVal := 0
	if isActive {
		activeVal = 1
	}

	res, err := r.db.ExecContext(ctx, query, activeVal, id)
	if err != nil {
		return fmt.Errorf("failed to update model active status: %w", err)
	}
	rowsAffected, err := res.RowsAffected()
	if err != nil {
		return fmt.Errorf("failed to check rows affected: %w", err)
	}
	if rowsAffected == 0 {
		return errors.New("model not found")
	}
	return nil
}
