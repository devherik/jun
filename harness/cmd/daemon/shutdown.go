// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package main

import (
	"context"
	"log/slog"
	"os"
	"strings"
	"time"
)

// grpcShutdownTimeout bounds GracefulStop. It waits for in-flight RPCs, and a workflow parked on a
// tool approval could otherwise hold SIGTERM for the whole approval timeout.
const grpcShutdownTimeout = 10 * time.Second

// grpcStopper is the part of *grpc.Server used by shutdownGRPC.
type grpcStopper interface {
	GracefulStop()
	Stop()
}

// shutdownGRPC stops accepting RPCs and waits for in-flight ones up to timeout, then force-closes
// the remaining connections (cancelling their contexts, which unblocks waiting handlers).
func shutdownGRPC(server grpcStopper, timeout time.Duration, logger *slog.Logger) {
	done := make(chan struct{})
	go func() {
		server.GracefulStop()
		close(done)
	}()
	select {
	case <-done:
	case <-time.After(timeout):
		logger.Warn("graceful gRPC shutdown timed out; forcing remaining connections closed", slog.Duration("timeout", timeout))
		server.Stop()
		<-done
	}
}

// mcpStopper is the part of the MCP server manager used by stopMCPServers.
type mcpStopper interface {
	GetRunningServers(ctx context.Context) ([]string, error)
	StopServer(ctx context.Context, name string) error
}

// stopMCPServers terminates every running MCP child process.
func stopMCPServers(manager mcpStopper, logger *slog.Logger) {
	names, err := manager.GetRunningServers(context.Background())
	if err != nil {
		logger.Error("failed to list running MCP servers", slog.String("error", err.Error()))
		return
	}
	for _, name := range names {
		logger.Info("stopping active MCP server", slog.String("server_name", name))
		if err := manager.StopServer(context.Background(), name); err != nil {
			logger.Error("failed to stop MCP server", slog.String("server_name", name), slog.String("error", err.Error()))
		}
	}
}

// removeAuthToken deletes the token file, but only if it still holds this daemon's token: another
// daemon instance may have replaced it since.
func removeAuthToken(path, token string, logger *slog.Logger) {
	data, err := os.ReadFile(path)
	if err != nil || strings.TrimSpace(string(data)) != token {
		return
	}
	if err := os.Remove(path); err != nil {
		logger.Warn("failed to remove auth token file", slog.String("path", path), slog.String("error", err.Error()))
	}
}
