// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase

import (
	"context"
	"errors"
	"strings"

	"github.com/devherik/jun/harness/core/domain"
)

// RAGSearcher defines the search capability against indexed document chunks.
type RAGSearcher interface {
	Search(ctx context.Context, query string, limit int) ([]domain.DocumentChunkResult, error)
}

// RAGRepository defines the contracts for indexing and performing full-text matches.
type RAGRepository interface {
	RAGSearcher
	IndexDocument(ctx context.Context, docName string, chunks []string) error
	DeleteDocument(ctx context.Context, docName string) error
	Clear(ctx context.Context) error
	ListDocuments(ctx context.Context) ([]domain.IndexedDocument, error)
}

// IndexDocumentRequest encapsulates parameters for document indexing.
type IndexDocumentRequest struct {
	DocumentName string
	Content      string
}

// IndexDocumentUseCase handles document preparation, chunking, and repository persistence.
type IndexDocumentUseCase struct {
	ragRepo   RAGRepository
	chunkSize int
	guardrail *domain.InputGuardrail
}

// NewIndexDocumentUseCase constructs a new IndexDocumentUseCase with default chunk size of 500 characters/runes.
func NewIndexDocumentUseCase(ragRepo RAGRepository) *IndexDocumentUseCase {
	return &IndexDocumentUseCase{
		ragRepo:   ragRepo,
		chunkSize: 500,
		guardrail: domain.NewInputGuardrail(),
	}
}

// WithGuardrail sets a custom guardrail for document inspection.
func (uc *IndexDocumentUseCase) WithGuardrail(g *domain.InputGuardrail) *IndexDocumentUseCase {
	if g != nil {
		uc.guardrail = g
	}
	return uc
}

// Execute slices content into paragraph-aware chunks and stores them via RAGRepository.
func (uc *IndexDocumentUseCase) Execute(ctx context.Context, req IndexDocumentRequest) error {
	if uc.ragRepo == nil {
		return errors.New("rag repository is not initialized")
	}
	if strings.TrimSpace(req.DocumentName) == "" {
		return errors.New("document name cannot be empty")
	}
	if uc.guardrail != nil {
		if err := uc.guardrail.ValidateDocument(req.DocumentName, req.Content); err != nil {
			return err
		}
	}
	chunks := domain.ChunkText(req.Content, uc.chunkSize)
	return uc.ragRepo.IndexDocument(ctx, req.DocumentName, chunks)
}
