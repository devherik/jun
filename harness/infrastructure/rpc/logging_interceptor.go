// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"context"
	"log/slog"
	"time"

	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/peer"
	"google.golang.org/grpc/status"
)

// UnaryLoggingInterceptor returns a grpc.UnaryServerInterceptor that logs every unary RPC call with structured details.
func UnaryLoggingInterceptor(logger *slog.Logger) grpc.UnaryServerInterceptor {
	return func(
		ctx context.Context,
		req any,
		info *grpc.UnaryServerInfo,
		handler grpc.UnaryHandler,
	) (any, error) {
		start := time.Now()
		peerAddr := "unknown"
		if p, ok := peer.FromContext(ctx); ok {
			peerAddr = p.Addr.String()
		}

		logger.Debug("gRPC unary call received",
			slog.String("method", info.FullMethod),
			slog.String("peer", peerAddr),
		)

		resp, err := handler(ctx, req)
		duration := time.Since(start)

		st, _ := status.FromError(err)
		statusCode := st.Code()

		if err != nil && statusCode != codes.OK {
			logger.Error("gRPC unary call failed",
				slog.String("method", info.FullMethod),
				slog.String("peer", peerAddr),
				slog.Duration("duration", duration),
				slog.Int64("duration_ms", duration.Milliseconds()),
				slog.String("status_code", statusCode.String()),
				slog.String("error", err.Error()),
			)
		} else {
			logger.Info("gRPC unary call completed",
				slog.String("method", info.FullMethod),
				slog.String("peer", peerAddr),
				slog.Duration("duration", duration),
				slog.Int64("duration_ms", duration.Milliseconds()),
				slog.String("status_code", statusCode.String()),
			)
		}

		return resp, err
	}
}

// StreamLoggingInterceptor returns a grpc.StreamServerInterceptor that logs streaming RPC lifecycles with structured details.
func StreamLoggingInterceptor(logger *slog.Logger) grpc.StreamServerInterceptor {
	return func(
		srv any,
		ss grpc.ServerStream,
		info *grpc.StreamServerInfo,
		handler grpc.StreamHandler,
	) error {
		start := time.Now()
		peerAddr := "unknown"
		if p, ok := peer.FromContext(ss.Context()); ok {
			peerAddr = p.Addr.String()
		}

		logger.Info("gRPC stream connection started",
			slog.String("method", info.FullMethod),
			slog.String("peer", peerAddr),
			slog.Bool("is_client_stream", info.IsClientStream),
			slog.Bool("is_server_stream", info.IsServerStream),
		)

		err := handler(srv, ss)
		duration := time.Since(start)

		st, _ := status.FromError(err)
		statusCode := st.Code()

		if err != nil && statusCode != codes.OK && statusCode != codes.Canceled {
			logger.Error("gRPC stream connection terminated with error",
				slog.String("method", info.FullMethod),
				slog.String("peer", peerAddr),
				slog.Duration("duration", duration),
				slog.Int64("duration_ms", duration.Milliseconds()),
				slog.String("status_code", statusCode.String()),
				slog.String("error", err.Error()),
			)
		} else {
			logger.Info("gRPC stream connection closed",
				slog.String("method", info.FullMethod),
				slog.String("peer", peerAddr),
				slog.Duration("duration", duration),
				slog.Int64("duration_ms", duration.Milliseconds()),
				slog.String("status_code", statusCode.String()),
			)
		}

		return err
	}
}
