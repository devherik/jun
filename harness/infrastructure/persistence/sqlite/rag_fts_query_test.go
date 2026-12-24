// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite_test

import (
	"context"
	"testing"

	"github.com/devherik/jun/harness/infrastructure/persistence/sqlite"
)

func TestRAGRepository_SearchTreatsQuerySyntaxAsLiteralText(t *testing.T) {
	manager, err := sqlite.NewDBManager(":memory:")
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer manager.Close()
	repo := sqlite.NewRAGRepository(manager.SQLDB())
	ctx := context.Background()

	if err := repo.IndexDocument(ctx, "notes.txt", []string{
		"Do not panic and say hello to the team.",
		"Use OR conditions sparingly in SQL.",
	}); err != nil {
		t.Fatalf("index: %v", err)
	}

	// Each of these used to be a SQLite FTS5 syntax error, failing the agent's rag_search tool.
	for _, query := range []string{`say "hello`, `hello AND`, `NOT panic`, `AND`, `"`, `OR OR`, `NEAR(`, `team"s`} {
		if _, err := repo.Search(ctx, query, 5); err != nil {
			t.Errorf("Search(%q) returned an error: %v", query, err)
		}
	}

	// Operator words are searched as words: "not" and "or" appear in the indexed text.
	results, err := repo.Search(ctx, "NOT panic", 5)
	if err != nil || len(results) != 1 {
		t.Fatalf(`expected "NOT panic" to match the chunk containing "not panic", got %d results, err %v`, len(results), err)
	}
	if results, _ := repo.Search(ctx, "OR conditions", 5); len(results) != 1 {
		t.Errorf(`expected "OR conditions" to match literally, got %d results`, len(results))
	}

	// Terms are still combined with AND, as before.
	if results, _ := repo.Search(ctx, "panic SQL", 5); len(results) != 0 {
		t.Errorf("expected no chunk to contain both terms, got %d results", len(results))
	}
}
