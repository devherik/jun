// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

import "time"

// DocumentChunk represents a parsed chunk of document content.
type DocumentChunk struct {
	ID           int64
	DocumentName string
	ChunkIndex   int
	Content      string
	Metadata     string
	CreatedAt    time.Time
}

// DocumentChunkResult represents a BM25 matched search result.
type DocumentChunkResult struct {
	Chunk *DocumentChunk
	Score float64
}

// IndexedDocument represents summary metadata of an indexed document in the RAG store.
type IndexedDocument struct {
	Name       string
	ChunkCount int
	CreatedAt  time.Time
}
