// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"context"
	"math"

	"github.com/devherik/jun/harness/core/usecase"
	"github.com/devherik/jun/harness/infrastructure/rpc/pb"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

// RAGHandler handles gRPC requests for document indexing, semantic search, and index management.
type RAGHandler struct {
	ragRepo      usecase.RAGRepository
	indexUseCase *usecase.IndexDocumentUseCase
}

// NewRAGHandler creates a new RAGHandler instance.
func NewRAGHandler(
	ragRepo usecase.RAGRepository,
	indexUseCase *usecase.IndexDocumentUseCase,
) *RAGHandler {
	if indexUseCase == nil && ragRepo != nil {
		indexUseCase = usecase.NewIndexDocumentUseCase(ragRepo)
	}
	return &RAGHandler{
		ragRepo:      ragRepo,
		indexUseCase: indexUseCase,
	}
}

// IndexDocument indexes a document by delegating text chunking and persistence to IndexDocumentUseCase.
func (h *RAGHandler) IndexDocument(ctx context.Context, req *pb.IndexDocumentRequest) (*pb.Empty, error) {
	if h.indexUseCase == nil {
		return nil, status.Error(codes.Internal, "rag index use case is not initialized")
	}
	if err := h.indexUseCase.Execute(ctx, usecase.IndexDocumentRequest{
		DocumentName: req.DocumentName,
		Content:      req.Content,
	}); err != nil {
		return nil, ToStatus(err)
	}
	return &pb.Empty{}, nil
}

// SearchDocuments performs BM25 lexical ranking matches using SQLite FTS5.
func (h *RAGHandler) SearchDocuments(ctx context.Context, req *pb.SearchDocumentsRequest) (*pb.SearchDocumentsResponse, error) {
	if h.ragRepo == nil {
		return nil, status.Error(codes.Internal, "rag repository is not initialized")
	}
	limit := int(req.MaxResults)
	if limit <= 0 {
		limit = 10
	}
	results, err := h.ragRepo.Search(ctx, req.Query, limit)
	if err != nil {
		return nil, ToStatus(err)
	}

	var pbResults []*pb.DocumentChunkResult
	for _, res := range results {
		pbResults = append(pbResults, &pb.DocumentChunkResult{
			Id:           safeInt64ToInt32(res.Chunk.ID),
			DocumentName: res.Chunk.DocumentName,
			ChunkIndex:   safeInt32(res.Chunk.ChunkIndex),
			Content:      res.Chunk.Content,
			Score:        float32(res.Score),
		})
	}

	return &pb.SearchDocumentsResponse{Results: pbResults}, nil
}

// ClearDocuments clears all document index chunks from SQLite.
func (h *RAGHandler) ClearDocuments(ctx context.Context, _ *pb.Empty) (*pb.Empty, error) {
	if h.ragRepo == nil {
		return nil, status.Error(codes.Internal, "rag repository is not initialized")
	}
	if err := h.ragRepo.Clear(ctx); err != nil {
		return nil, ToStatus(err)
	}
	return &pb.Empty{}, nil
}

// ListDocuments retrieves all indexed document summaries from SQLite repository.
func (h *RAGHandler) ListDocuments(ctx context.Context, _ *pb.Empty) (*pb.ListDocumentsResponse, error) {
	if h.ragRepo == nil {
		return nil, status.Error(codes.Internal, "rag repository is not initialized")
	}
	docs, err := h.ragRepo.ListDocuments(ctx)
	if err != nil {
		return nil, ToStatus(err)
	}

	var pbDocs []*pb.IndexedDocument
	for _, d := range docs {
		pbDocs = append(pbDocs, &pb.IndexedDocument{
			Name:       d.Name,
			ChunkCount: safeInt32(d.ChunkCount),
			CreatedAt:  d.CreatedAt.Format("2006-01-02 15:04:05"),
		})
	}

	return &pb.ListDocumentsResponse{Documents: pbDocs}, nil
}

func safeInt32(val int) int32 {
	if val > math.MaxInt32 {
		return math.MaxInt32
	}
	if val < math.MinInt32 {
		return math.MinInt32
	}
	// #nosec G115 -- bounded by math.MaxInt32 and math.MinInt32
	return int32(val)
}

func safeInt64ToInt32(val int64) int32 {
	if val > math.MaxInt32 {
		return math.MaxInt32
	}
	if val < math.MinInt32 {
		return math.MinInt32
	}
	// #nosec G115 -- bounded by math.MaxInt32 and math.MinInt32
	return int32(val)
}

// DeleteDocument removes all chunks and purges the FTS5 index for a specific document.
func (h *RAGHandler) DeleteDocument(ctx context.Context, req *pb.DeleteDocumentRequest) (*pb.Empty, error) {
	if h.ragRepo == nil {
		return nil, status.Error(codes.Internal, "rag repository is not initialized")
	}
	if req.DocumentName == "" {
		return nil, status.Error(codes.InvalidArgument, "document name cannot be empty")
	}
	if err := h.ragRepo.DeleteDocument(ctx, req.DocumentName); err != nil {
		return nil, ToStatus(err)
	}
	return &pb.Empty{}, nil
}

// --- Server gRPC Method Delegations ---

func (s *Server) IndexDocument(ctx context.Context, req *pb.IndexDocumentRequest) (*pb.Empty, error) {
	return s.rag.IndexDocument(ctx, req)
}

func (s *Server) SearchDocuments(ctx context.Context, req *pb.SearchDocumentsRequest) (*pb.SearchDocumentsResponse, error) {
	return s.rag.SearchDocuments(ctx, req)
}

func (s *Server) ClearDocuments(ctx context.Context, req *pb.Empty) (*pb.Empty, error) {
	return s.rag.ClearDocuments(ctx, req)
}

func (s *Server) ListDocuments(ctx context.Context, req *pb.Empty) (*pb.ListDocumentsResponse, error) {
	return s.rag.ListDocuments(ctx, req)
}

func (s *Server) DeleteDocument(ctx context.Context, req *pb.DeleteDocumentRequest) (*pb.Empty, error) {
	return s.rag.DeleteDocument(ctx, req)
}
