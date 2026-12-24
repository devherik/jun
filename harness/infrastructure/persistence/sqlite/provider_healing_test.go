// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite_test

import (
	"context"
	"testing"

	"github.com/devherik/jun-harness/infrastructure/persistence/sqlite"
)

func TestDBManager_StandardProviderSeedingAndOrphanHealing(t *testing.T) {
	manager, err := sqlite.NewDBManager(":memory:")
	if err != nil {
		t.Fatalf("failed to initialize db manager: %v", err)
	}
	defer manager.Close()

	db := manager.SQLDB()
	ctx := context.Background()

	// 1. Verify standard providers were seeded
	rows, err := db.QueryContext(ctx, "SELECT provider, is_active FROM llm_providers")
	if err != nil {
		t.Fatalf("failed to query llm_providers: %v", err)
	}
	defer rows.Close()

	providersMap := make(map[string]int)
	for rows.Next() {
		var p string
		var active int
		if err := rows.Scan(&p, &active); err != nil {
			t.Fatalf("scan failed: %v", err)
		}
		providersMap[p] = active
	}

	expectedProviders := []string{"GEMINI", "OPENAI", "ANTHROPIC", "OLLAMA", "CUSTOM"}
	for _, exp := range expectedProviders {
		if _, ok := providersMap[exp]; !ok {
			t.Errorf("expected provider %q to be seeded, but was missing", exp)
		}
	}
	if providersMap["GEMINI"] != 1 {
		t.Errorf("expected default active provider to be GEMINI (1), got %d", providersMap["GEMINI"])
	}

	// 2. Orphaned models are repaired when a database from before schema versioning
	// (user_version 0) is opened. Simulate one: insert an orphan and reset the version.
	orphanedProviderID := "00000000-0000-0000-0000-000000000000"
	_, _ = db.Exec("PRAGMA foreign_keys = OFF;")
	_, err = db.ExecContext(ctx, `
INSERT INTO llm_models (id, provider_id, model_name, display_name, is_active)
VALUES ('m-orphan-1111-2222-3333-444444444444', ?, 'gemini-3.7-flash', 'Gemini 3.7 Flash', 1);
`, orphanedProviderID)
	_, _ = db.Exec("PRAGMA foreign_keys = ON;")
	if err != nil {
		t.Fatalf("failed to insert orphan model: %v", err)
	}
	if _, err := db.Exec("PRAGMA user_version = 0;"); err != nil {
		t.Fatalf("failed to reset user_version: %v", err)
	}

	if err := manager.Migrate(); err != nil {
		t.Fatalf("migrating the legacy database failed: %v", err)
	}

	// Verify model's provider_id is now healed to Gemini's provider ID
	var geminiID string
	err = db.QueryRowContext(ctx, "SELECT id FROM llm_providers WHERE provider = 'GEMINI'").Scan(&geminiID)
	if err != nil {
		t.Fatalf("failed to get Gemini provider ID: %v", err)
	}

	var healedProviderID string
	err = db.QueryRowContext(ctx, "SELECT provider_id FROM llm_models WHERE id = 'm-orphan-1111-2222-3333-444444444444'").Scan(&healedProviderID)
	if err != nil {
		t.Fatalf("failed to query healed model: %v", err)
	}

	if healedProviderID != geminiID {
		t.Errorf("expected model provider_id to be healed to %s, got %s", geminiID, healedProviderID)
	}
}
