// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc_test

import (
	"bytes"
	"context"
	"errors"
	"log/slog"
	"strings"
	"testing"

	"github.com/devherik/jun-harness/infrastructure/rpc"
	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

type dummyServerStream struct {
	grpc.ServerStream
	ctx context.Context
}

func (d *dummyServerStream) Context() context.Context {
	if d.ctx != nil {
		return d.ctx
	}
	return context.Background()
}

func TestLoggingInterceptors(t *testing.T) {
	var buf bytes.Buffer
	logger := slog.New(slog.NewTextHandler(&buf, &slog.HandlerOptions{Level: slog.LevelDebug}))

	t.Run("UnaryLoggingInterceptor_Success", func(t *testing.T) {
		buf.Reset()
		interceptor := rpc.UnaryLoggingInterceptor(logger)

		handler := func(ctx context.Context, req any) (any, error) {
			return "ok_response", nil
		}

		info := &grpc.UnaryServerInfo{FullMethod: "/daemon.DaemonService/GetSession"}
		resp, err := interceptor(context.Background(), "request_payload", info, handler)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if resp != "ok_response" {
			t.Fatalf("unexpected response: %v", resp)
		}

		logOutput := buf.String()
		if !strings.Contains(logOutput, "/daemon.DaemonService/GetSession") {
			t.Errorf("expected method in log output, got: %s", logOutput)
		}
		if !strings.Contains(logOutput, "completed") {
			t.Errorf("expected 'completed' in log output, got: %s", logOutput)
		}
	})

	t.Run("UnaryLoggingInterceptor_Error", func(t *testing.T) {
		buf.Reset()
		interceptor := rpc.UnaryLoggingInterceptor(logger)

		handler := func(ctx context.Context, req any) (any, error) {
			return nil, status.Error(codes.NotFound, "session not found")
		}

		info := &grpc.UnaryServerInfo{FullMethod: "/daemon.DaemonService/GetSession"}
		_, err := interceptor(context.Background(), "request_payload", info, handler)
		if err == nil {
			t.Fatal("expected error, got nil")
		}

		logOutput := buf.String()
		if !strings.Contains(logOutput, "failed") {
			t.Errorf("expected 'failed' in log output, got: %s", logOutput)
		}
		if !strings.Contains(logOutput, "NotFound") {
			t.Errorf("expected 'NotFound' in log output, got: %s", logOutput)
		}
	})

	t.Run("StreamLoggingInterceptor_Lifecycle", func(t *testing.T) {
		buf.Reset()
		interceptor := rpc.StreamLoggingInterceptor(logger)

		handler := func(srv any, stream grpc.ServerStream) error {
			return errors.New("stream processing failed")
		}

		info := &grpc.StreamServerInfo{
			FullMethod:     "/daemon.DaemonService/ExecuteWorkflow",
			IsServerStream: true,
		}

		stream := &dummyServerStream{ctx: context.Background()}
		err := interceptor(nil, stream, info, handler)
		if err == nil {
			t.Fatal("expected error from stream handler, got nil")
		}

		logOutput := buf.String()
		if !strings.Contains(logOutput, "ExecuteWorkflow") {
			t.Errorf("expected ExecuteWorkflow in stream log output, got: %s", logOutput)
		}
		if !strings.Contains(logOutput, "stream connection started") {
			t.Errorf("expected start log in output, got: %s", logOutput)
		}
		if !strings.Contains(logOutput, "stream processing failed") {
			t.Errorf("expected error log in output, got: %s", logOutput)
		}
	})
}
