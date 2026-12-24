// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc_test

import (
	"bytes"
	"context"
	"log/slog"
	"strings"
	"testing"

	"github.com/devherik/jun-harness/infrastructure/rpc"
	"github.com/devherik/jun-harness/infrastructure/rpc/pb"
	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

func TestUnaryRecoveryInterceptor_TurnsPanicIntoInternal(t *testing.T) {
	var logs bytes.Buffer
	logger := slog.New(slog.NewTextHandler(&logs, nil))
	panicking := func(ctx context.Context, req any) (any, error) {
		var m map[string]int
		m["boom"] = 1 // nil map write: a real runtime panic
		return nil, nil
	}

	resp, err := rpc.UnaryRecoveryInterceptor(logger)(context.Background(), nil, &grpc.UnaryServerInfo{FullMethod: "/test/Unary"}, panicking)

	if status.Code(err) != codes.Internal {
		t.Fatalf("expected codes.Internal, got %v", err)
	}
	if resp != nil {
		t.Errorf("expected nil response, got %v", resp)
	}
	if !strings.Contains(logs.String(), "/test/Unary") || !strings.Contains(logs.String(), "recovered panic") {
		t.Errorf("expected the panic to be logged with its method, got:\n%s", logs.String())
	}
	if strings.Contains(err.Error(), "nil map") {
		t.Errorf("panic details must not leak to the client: %v", err)
	}
}

func TestStreamRecoveryInterceptor_TurnsPanicIntoInternal(t *testing.T) {
	logger := slog.New(slog.NewTextHandler(&bytes.Buffer{}, nil))
	panicking := func(srv any, ss grpc.ServerStream) error { panic("boom") }

	err := rpc.StreamRecoveryInterceptor(logger)(nil, &dummyServerStream{}, &grpc.StreamServerInfo{FullMethod: "/test/Stream"}, panicking)

	if status.Code(err) != codes.Internal {
		t.Fatalf("expected codes.Internal, got %v", err)
	}
}

func TestRecoveryInterceptors_PassThroughNormalResults(t *testing.T) {
	logger := slog.New(slog.NewTextHandler(&bytes.Buffer{}, nil))
	want := status.Error(codes.NotFound, "nope")
	_, err := rpc.UnaryRecoveryInterceptor(logger)(context.Background(), nil, &grpc.UnaryServerInfo{}, func(ctx context.Context, req any) (any, error) {
		return nil, want
	})
	if status.Code(err) != codes.NotFound {
		t.Errorf("expected handler error to pass through unchanged, got %v", err)
	}
}

func TestHandlers_RejectMissingNestedMessages(t *testing.T) {
	// Both used to dereference a nil nested message and panic, crashing the whole daemon.
	err := rpc.NewWorkflowHandler(nil).ExecuteWorkflow(&pb.WorkflowRequest{SessionId: "s"}, nil)
	if status.Code(err) != codes.InvalidArgument {
		t.Errorf("ExecuteWorkflow without agent: expected InvalidArgument, got %v", err)
	}

	_, err = rpc.NewMCPHandler(nil, nil, nil, nil, nil, nil).SaveMCPServer(context.Background(), &pb.SaveMCPServerRequest{})
	if status.Code(err) != codes.InvalidArgument {
		t.Errorf("SaveMCPServer without server: expected InvalidArgument, got %v", err)
	}
}
