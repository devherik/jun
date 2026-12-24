// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"database/sql"
	"fmt"
	"strings"
	"time"
	"unicode"

	"github.com/devherik/jun/harness/core/domain"
)

// sanitizeFTS5Query turns free text into an FTS5 query that matches every word literally. Each
// term is wrapped in double quotes, so words like AND/OR/NOT/NEAR are searched as words instead of
// parsed as operators, and stray quotes can no longer leave a string unterminated (both used to be
// syntax errors that failed the agent's rag_search). Terms are still combined with an implicit AND.
func sanitizeFTS5Query(rawQuery string) string {
	terms := strings.FieldsFunc(rawQuery, func(r rune) bool {
		return !unicode.IsLetter(r) && !unicode.IsDigit(r)
	})
	if len(terms) == 0 {
		return ""
	}
	for i, term := range terms {
		terms[i] = `"` + term + `"`
	}
	return strings.Join(terms, " ")
}

// RAGRepository implements the usecase.RAGRepository interface using SQLite and FTS5.
type RAGRepository struct {
	db *sql.DB
}

// NewRAGRepository creates a new SQLite RAGRepository.
func NewRAGRepository(db *sql.DB) *RAGRepository {
	return &RAGRepository{db: db}
}

// IndexDocument indexes document chunks into the database.
func (r *RAGRepository) IndexDocument(ctx context.Context, docName string, chunks []string) error {
	tx, err := r.db.BeginTx(ctx, nil)
	if err != nil {
		return fmt.Errorf("failed to begin index transaction: %w", err)
	}
	defer func() {
		_ = tx.Rollback()
	}()

	// Delete any existing chunks for this document to ensure idempotent re-indexing.
	// Triggers automatically purge old FTS5 index records.
	deleteQuery := `DELETE FROM document_chunks WHERE document_name = ?;`
	if _, err := tx.ExecContext(ctx, deleteQuery, docName); err != nil {
		return fmt.Errorf("failed to purge existing document chunks for %s: %w", docName, err)
	}

	insertQuery := `
INSERT INTO document_chunks (document_name, chunk_index, content)
VALUES (?, ?, ?);
`
	stmt, err := tx.PrepareContext(ctx, insertQuery)
	if err != nil {
		return fmt.Errorf("failed to prepare insert statement: %w", err)
	}
	defer stmt.Close()

	for idx, chunk := range chunks {
		_, err := stmt.ExecContext(ctx, docName, idx, chunk)
		if err != nil {
			return fmt.Errorf("failed to insert document chunk %d: %w", idx, err)
		}
	}

	if err := tx.Commit(); err != nil {
		return fmt.Errorf("failed to commit index transaction: %w", err)
	}

	return nil
}

// ListDocuments retrieves summary metadata for all distinct indexed documents.
func (r *RAGRepository) ListDocuments(ctx context.Context) ([]domain.IndexedDocument, error) {
	query := `
SELECT document_name, COUNT(*) as chunk_count, MIN(created_at) as created_at
FROM document_chunks
GROUP BY document_name
ORDER BY MIN(created_at) DESC;
`
	rows, err := r.db.QueryContext(ctx, query)
	if err != nil {
		return nil, fmt.Errorf("failed to query indexed documents: %w", err)
	}
	defer rows.Close()

	var documents []domain.IndexedDocument
	for rows.Next() {
		var doc domain.IndexedDocument
		var createdAtRaw any
		if err := rows.Scan(&doc.Name, &doc.ChunkCount, &createdAtRaw); err != nil {
			return nil, fmt.Errorf("failed to scan indexed document: %w", err)
		}
		doc.CreatedAt = parseSQLiteTime(createdAtRaw)
		documents = append(documents, doc)
	}

	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error during rows iteration: %w", err)
	}

	return documents, nil
}

func parseSQLiteTime(raw any) time.Time {
	if t, ok := raw.(time.Time); ok {
		return t
	}
	if s, ok := raw.(string); ok {
		formats := []string{
			time.RFC3339,
			"2006-01-02 15:04:05",
			"2006-01-02T15:04:05Z",
			"2006-01-02 15:04:05.999999999-07:00",
		}
		for _, f := range formats {
			if parsed, err := time.Parse(f, s); err == nil {
				return parsed
			}
		}
	}
	return time.Now()
}

// Search queries the FTS5 virtual index and joins back to retrieve matching chunks ordered by relevance.
func (r *RAGRepository) Search(ctx context.Context, query string, limit int) ([]domain.DocumentChunkResult, error) {
	sanitizedQuery := sanitizeFTS5Query(query)
	if sanitizedQuery == "" {
		return nil, nil
	}

	// SQLite FTS5 MATCH query with BM25 score
	// Note: lower score means higher relevance in BM25 ranking.
	searchQuery := `
SELECT c.id, c.document_name, c.chunk_index, c.content, c.metadata, c.created_at, bm25(document_chunks_fts) as score
FROM document_chunks c
JOIN document_chunks_fts ON c.id = document_chunks_fts.rowid
WHERE document_chunks_fts MATCH ?
ORDER BY score ASC
LIMIT ?;
`
	rows, err := r.db.QueryContext(ctx, searchQuery, sanitizedQuery, limit)
	if err != nil {
		return nil, fmt.Errorf("FTS5 query failed: %w", err)
	}
	defer rows.Close()

	var results []domain.DocumentChunkResult
	for rows.Next() {
		var chunk domain.DocumentChunk
		var score float64
		err := rows.Scan(
			&chunk.ID,
			&chunk.DocumentName,
			&chunk.ChunkIndex,
			&chunk.Content,
			&chunk.Metadata,
			&chunk.CreatedAt,
			&score,
		)
		if err != nil {
			return nil, fmt.Errorf("failed to scan matching document chunk: %w", err)
		}
		results = append(results, domain.DocumentChunkResult{
			Chunk: &chunk,
			Score: score,
		})
	}

	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("rows iteration encountered an error: %w", err)
	}

	return results, nil
}

// DeleteDocument deletes all chunks associated with the document name.
func (r *RAGRepository) DeleteDocument(ctx context.Context, docName string) error {
	query := "DELETE FROM document_chunks WHERE document_name = ?;"
	_, err := r.db.ExecContext(ctx, query, docName)
	if err != nil {
		return fmt.Errorf("failed to delete document chunks for %s: %w", docName, err)
	}
	return nil
}

// Clear removes all indexed document chunks.
func (r *RAGRepository) Clear(ctx context.Context) error {
	// Triggers automatically clear the virtual index when document_chunks rows are deleted.
	query := "DELETE FROM document_chunks;"
	_, err := r.db.ExecContext(ctx, query)
	if err != nil {
		return fmt.Errorf("failed to clear document chunks: %w", err)
	}
	return nil
}
