// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite_test

import (
	"context"
	"testing"

	"github.com/devherik/jun-harness/infrastructure/persistence/sqlite"
)

func TestRAGRepository(t *testing.T) {
	// Set up DBManager with an in-memory database.
	// Since migrations don't have RAG tables yet, this might fail at startup.
	manager, err := sqlite.NewDBManager(":memory:")
	if err != nil {
		t.Fatalf("failed to initialize db manager: %v", err)
	}
	defer manager.Close()

	db := manager.SQLDB()
	repo := sqlite.NewRAGRepository(db)
	ctx := context.Background()

	t.Run("Index and Search BM25 matching", func(t *testing.T) {
		docName := "clean_code.txt"
		chunks := []string{
			"Clean architecture keeps business logic decoupled from outer details like database or web frameworks.",
			"Flutter BLoC maps event streams directly to state emissions for reactive UI rendering.",
			"SQLite FTS5 is a virtual table module providing full-text search index matching.",
		}

		// Index
		err := repo.IndexDocument(ctx, docName, chunks)
		if err != nil {
			t.Fatalf("failed to index document: %v", err)
		}

		// Search for "architecture"
		results, err := repo.Search(ctx, "architecture", 5)
		if err != nil {
			t.Fatalf("search failed: %v", err)
		}
		if len(results) == 0 {
			t.Errorf("expected search matches for 'architecture', got 0")
		} else {
			firstMatch := results[0]
			if firstMatch.Chunk.DocumentName != docName {
				t.Errorf("expected document name %q, got %q", docName, firstMatch.Chunk.DocumentName)
			}
			expectedSubstr := "Clean architecture"
			if firstMatch.Chunk.Content[:18] != expectedSubstr {
				t.Errorf("expected first match content to contain %q, got %q", expectedSubstr, firstMatch.Chunk.Content)
			}
		}

		// Search for non-existent word
		results, err = repo.Search(ctx, "missingword", 5)
		if err != nil {
			t.Fatalf("search failed: %v", err)
		}
		if len(results) != 0 {
			t.Errorf("expected 0 results for non-existent word, got %d", len(results))
		}
	})

	t.Run("Clear indexed documents", func(t *testing.T) {
		docName := "sample.txt"
		chunks := []string{"Some indexable content."}

		if err := repo.IndexDocument(ctx, docName, chunks); err != nil {
			t.Fatalf("failed to index: %v", err)
		}

		// Clear
		if err := repo.Clear(ctx); err != nil {
			t.Fatalf("failed to clear: %v", err)
		}

		// Search should return empty
		results, err := repo.Search(ctx, "content", 5)
		if err != nil {
			t.Fatalf("search failed: %v", err)
		}
		if len(results) != 0 {
			t.Errorf("expected 0 results after clear, got %d", len(results))
		}
	})

	t.Run("ListDocuments and DeleteDocument purges FTS5 index", func(t *testing.T) {
		// Clean slate
		_ = repo.Clear(ctx)

		docA := "alpha.md"
		docB := "beta.md"

		if err := repo.IndexDocument(ctx, docA, []string{"UniqueKeywordAlpha in document A", "Second chunk of document A"}); err != nil {
			t.Fatalf("failed to index docA: %v", err)
		}
		if err := repo.IndexDocument(ctx, docB, []string{"UniqueKeywordBeta in document B"}); err != nil {
			t.Fatalf("failed to index docB: %v", err)
		}

		// Verify ListDocuments returns both documents with correct chunk counts
		docs, err := repo.ListDocuments(ctx)
		if err != nil {
			t.Fatalf("failed to list documents: %v", err)
		}
		if len(docs) != 2 {
			t.Fatalf("expected 2 documents, got %d", len(docs))
		}

		docMap := make(map[string]int)
		for _, d := range docs {
			docMap[d.Name] = d.ChunkCount
		}
		if docMap[docA] != 2 {
			t.Errorf("expected %s to have 2 chunks, got %d", docA, docMap[docA])
		}
		if docMap[docB] != 1 {
			t.Errorf("expected %s to have 1 chunk, got %d", docB, docMap[docB])
		}

		// Verify search finds UniqueKeywordAlpha before deletion
		matches, err := repo.Search(ctx, "UniqueKeywordAlpha", 5)
		if err != nil || len(matches) == 0 {
			t.Fatalf("expected search match for UniqueKeywordAlpha before delete")
		}

		// Delete docA
		if err := repo.DeleteDocument(ctx, docA); err != nil {
			t.Fatalf("failed to delete document %s: %v", docA, err)
		}

		// Verify ListDocuments only has docB
		docsAfter, err := repo.ListDocuments(ctx)
		if err != nil {
			t.Fatalf("failed to list documents after delete: %v", err)
		}
		if len(docsAfter) != 1 || docsAfter[0].Name != docB {
			t.Fatalf("expected only %s in list, got %+v", docB, docsAfter)
		}

		// Crucial test: Verify FTS5 virtual table index was purged for docA
		matchesAfter, err := repo.Search(ctx, "UniqueKeywordAlpha", 5)
		if err != nil {
			t.Fatalf("search failed: %v", err)
		}
		if len(matchesAfter) != 0 {
			t.Errorf("expected 0 FTS5 index matches for deleted document keyword, got %d", len(matchesAfter))
		}

		// Verify docB is still searchable
		matchesBeta, err := repo.Search(ctx, "UniqueKeywordBeta", 5)
		if err != nil || len(matchesBeta) == 0 {
			t.Errorf("expected docB to still be searchable after docA deletion")
		}
	})

	t.Run("Idempotent reindexing replaces old chunks and updates FTS5 index", func(t *testing.T) {
		_ = repo.Clear(ctx)

		doc := "versioned.txt"
		if err := repo.IndexDocument(ctx, doc, []string{"OldSecretContent v1"}); err != nil {
			t.Fatalf("initial index failed: %v", err)
		}

		// Re-index with new content
		if err := repo.IndexDocument(ctx, doc, []string{"NewUpdatedContent v2", "Another chunk v2"}); err != nil {
			t.Fatalf("reindex failed: %v", err)
		}

		docs, err := repo.ListDocuments(ctx)
		if err != nil {
			t.Fatalf("list documents failed: %v", err)
		}
		if len(docs) != 1 {
			t.Fatalf("expected 1 document in list, got %d", len(docs))
		}
		if docs[0].ChunkCount != 2 {
			t.Errorf("expected 2 chunks after re-index, got %d", docs[0].ChunkCount)
		}

		// Old content should be gone from FTS5
		oldMatches, err := repo.Search(ctx, "OldSecretContent", 5)
		if err != nil {
			t.Fatalf("search failed: %v", err)
		}
		if len(oldMatches) != 0 {
			t.Errorf("expected 0 matches for old content after re-index, got %d", len(oldMatches))
		}

		// New content should be present in FTS5
		newMatches, err := repo.Search(ctx, "NewUpdatedContent", 5)
		if err != nil || len(newMatches) == 0 {
			t.Errorf("expected new content to match in FTS5")
		}
	})
}
