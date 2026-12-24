// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"context"

	"github.com/devherik/jun/harness/core/usecase"
	"github.com/devherik/jun/harness/infrastructure/rpc/pb"

	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

// SessionHandler handles gRPC requests for chat sessions, messages, and archival.
type SessionHandler struct {
	sessionRepo    usecase.SessionRepository
	archiveUseCase *usecase.ArchiveChatSessionUseCase
	createUseCase  *usecase.CreateSessionUseCase
	deleteUseCase  *usecase.DeleteSessionUseCase
}

// NewSessionHandler creates a new SessionHandler instance, building default use cases if needed.
func NewSessionHandler(
	sessionRepo usecase.SessionRepository,
	archiveUseCase *usecase.ArchiveChatSessionUseCase,
	ragRepo usecase.RAGRepository,
) *SessionHandler {
	var createUC *usecase.CreateSessionUseCase
	var deleteUC *usecase.DeleteSessionUseCase
	if sessionRepo != nil {
		createUC = usecase.NewCreateSessionUseCase(sessionRepo)
		deleteUC = usecase.NewDeleteSessionUseCase(sessionRepo, ragRepo)
	}
	return NewSessionHandlerWithUseCases(sessionRepo, archiveUseCase, createUC, deleteUC)
}

// NewSessionHandlerWithUseCases creates a SessionHandler with explicitly injected use cases.
func NewSessionHandlerWithUseCases(
	sessionRepo usecase.SessionRepository,
	archiveUseCase *usecase.ArchiveChatSessionUseCase,
	createUseCase *usecase.CreateSessionUseCase,
	deleteUseCase *usecase.DeleteSessionUseCase,
) *SessionHandler {
	return &SessionHandler{
		sessionRepo:    sessionRepo,
		archiveUseCase: archiveUseCase,
		createUseCase:  createUseCase,
		deleteUseCase:  deleteUseCase,
	}
}

// CreateSession initializes a new ChatSession through the CreateSessionUseCase.
func (h *SessionHandler) CreateSession(ctx context.Context, req *pb.CreateSessionRequest) (*pb.CreateSessionResponse, error) {
	if h.createUseCase == nil {
		return nil, status.Error(codes.Internal, "create session use case is not initialized")
	}

	session, err := h.createUseCase.Execute(ctx, usecase.CreateSessionInput{
		Title:                req.Title,
		SystemPromptOverride: req.SystemPromptOverride,
	})
	if err != nil {
		return nil, ToStatus(err)
	}

	return &pb.CreateSessionResponse{
		Session: mapSessionToPb(session),
	}, nil
}

// GetSession retrieves an existing ChatSession.
func (h *SessionHandler) GetSession(ctx context.Context, req *pb.GetSessionRequest) (*pb.GetSessionResponse, error) {
	session, err := h.sessionRepo.GetSession(ctx, req.Id)
	if err != nil {
		return nil, ToStatus(err)
	}
	return &pb.GetSessionResponse{
		Session: mapSessionToPb(session),
	}, nil
}

// ListSessions lists all chat sessions.
func (h *SessionHandler) ListSessions(ctx context.Context, req *pb.Empty) (*pb.ListSessionsResponse, error) {
	sessions, err := h.sessionRepo.ListSessions(ctx)
	if err != nil {
		return nil, ToStatus(err)
	}

	var pbSessions []*pb.ChatSession
	for _, s := range sessions {
		pbSessions = append(pbSessions, mapSessionToPb(s))
	}
	return &pb.ListSessionsResponse{
		Sessions: pbSessions,
	}, nil
}

// DeleteSession deletes a chat session through DeleteSessionUseCase.
func (h *SessionHandler) DeleteSession(ctx context.Context, req *pb.DeleteSessionRequest) (*pb.Empty, error) {
	if h.deleteUseCase == nil {
		return nil, status.Error(codes.Internal, "delete session use case is not initialized")
	}

	if err := h.deleteUseCase.Execute(ctx, req.Id); err != nil {
		return nil, ToStatus(err)
	}
	return &pb.Empty{}, nil
}

// UpdateSessionTitle updates the title of an existing chat session.
func (h *SessionHandler) UpdateSessionTitle(ctx context.Context, req *pb.UpdateSessionTitleRequest) (*pb.Empty, error) {
	if req.SessionId == "" {
		return nil, status.Error(codes.InvalidArgument, "session_id cannot be empty")
	}
	if req.Title == "" {
		return nil, status.Error(codes.InvalidArgument, "title cannot be empty")
	}

	if err := h.sessionRepo.UpdateSessionTitle(ctx, req.SessionId, req.Title); err != nil {
		return nil, ToStatus(err)
	}

	return &pb.Empty{}, nil
}

// ArchiveSession archives a session, generates a summary, and indexes it to RAG.
func (h *SessionHandler) ArchiveSession(ctx context.Context, req *pb.ArchiveSessionRequest) (*pb.Empty, error) {
	session, err := h.sessionRepo.GetSession(ctx, req.SessionId)
	if err != nil {
		return nil, ToStatus(err)
	}

	messages, err := h.sessionRepo.GetSessionMessages(ctx, req.SessionId)
	if err != nil {
		return nil, ToStatus(err)
	}

	archiveReq := usecase.ArchiveRequest{
		Session:         session,
		Messages:        messages,
		MaxHistoryLimit: int(req.MaxHistoryLimit),
	}

	if err := h.archiveUseCase.Execute(ctx, archiveReq); err != nil {
		return nil, ToStatus(err)
	}

	return &pb.Empty{}, nil
}

// GetSessionMessages retrieves all messages for a session.
func (h *SessionHandler) GetSessionMessages(ctx context.Context, req *pb.GetSessionMessagesRequest) (*pb.GetSessionMessagesResponse, error) {
	messages, err := h.sessionRepo.GetSessionMessages(ctx, req.SessionId)
	if err != nil {
		return nil, ToStatus(err)
	}

	var pbMessages []*pb.Message
	for _, m := range messages {
		pbMessages = append(pbMessages, mapMessageToPb(m))
	}
	return &pb.GetSessionMessagesResponse{
		Messages: pbMessages,
	}, nil
}

// --- Server gRPC Method Delegations ---

func (s *Server) CreateSession(ctx context.Context, req *pb.CreateSessionRequest) (*pb.CreateSessionResponse, error) {
	return s.session.CreateSession(ctx, req)
}

func (s *Server) GetSession(ctx context.Context, req *pb.GetSessionRequest) (*pb.GetSessionResponse, error) {
	return s.session.GetSession(ctx, req)
}

func (s *Server) ListSessions(ctx context.Context, req *pb.Empty) (*pb.ListSessionsResponse, error) {
	return s.session.ListSessions(ctx, req)
}

func (s *Server) DeleteSession(ctx context.Context, req *pb.DeleteSessionRequest) (*pb.Empty, error) {
	return s.session.DeleteSession(ctx, req)
}

func (s *Server) UpdateSessionTitle(ctx context.Context, req *pb.UpdateSessionTitleRequest) (*pb.Empty, error) {
	return s.session.UpdateSessionTitle(ctx, req)
}

func (s *Server) ArchiveSession(ctx context.Context, req *pb.ArchiveSessionRequest) (*pb.Empty, error) {
	return s.session.ArchiveSession(ctx, req)
}

func (s *Server) GetSessionMessages(ctx context.Context, req *pb.GetSessionMessagesRequest) (*pb.GetSessionMessagesResponse, error) {
	return s.session.GetSessionMessages(ctx, req)
}
