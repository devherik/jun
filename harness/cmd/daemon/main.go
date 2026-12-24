// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package main

import (
	"context"
	"flag"
	"fmt"
	"log/slog"
	"net"
	"os"
	"os/signal"
	"strings"
	"syscall"
	"time"

	"github.com/devherik/jun-harness/core/usecase"
	"github.com/devherik/jun-harness/infrastructure/config"
	"github.com/devherik/jun-harness/infrastructure/llm"
	"github.com/devherik/jun-harness/infrastructure/mcp"
	"github.com/devherik/jun-harness/infrastructure/persistence/sqlite"
	"github.com/devherik/jun-harness/infrastructure/rpc"
	"github.com/devherik/jun-harness/infrastructure/rpc/pb"
	"github.com/devherik/jun-harness/infrastructure/security"
	"github.com/devherik/jun-harness/infrastructure/tools"

	"google.golang.org/grpc"
)

func isDevelopmentMode(devFlag bool) bool {
	if devFlag {
		return true
	}
	envDev := strings.ToLower(strings.TrimSpace(os.Getenv("DEVELOPMENT")))
	if envDev == "true" || envDev == "1" || envDev == "yes" {
		return true
	}
	envDevLower := strings.ToLower(strings.TrimSpace(os.Getenv("development")))
	if envDevLower == "true" || envDevLower == "1" || envDevLower == "yes" {
		return true
	}
	if strings.ToLower(strings.TrimSpace(os.Getenv("JUN_ENV"))) == "development" {
		return true
	}
	return false
}

func main() {
	// os.Exit skips deferred calls, so it only ever wraps run(): every cleanup in run (closing the
	// database last) is a defer or an explicit step that always executes before the exit.
	os.Exit(run())
}

func run() int {
	// 1. Parse command line flags
	portFlag := flag.Int("port", 50051, "gRPC server port to bind to localhost")
	configFlag := flag.String("config", "config.json", "path to the physical config.json file")
	dbFlag := flag.String("db", "jun.db", "path to the SQLite database file")
	devFlag := flag.Bool("dev", false, "run sidecar in development mode with verbose structured logging")
	tokenFileFlag := flag.String("token-file", security.DefaultAuthTokenPath(), "path where the per-boot gRPC bearer token is written (0600)")
	flag.Parse()

	devMode := isDevelopmentMode(*devFlag)

	// 2. Configure Structured Logger (slog)
	var logger *slog.Logger
	if devMode {
		logger = slog.New(slog.NewTextHandler(os.Stdout, &slog.HandlerOptions{
			Level:     slog.LevelDebug,
			AddSource: true,
		}))
	} else {
		logger = slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{
			Level: slog.LevelInfo,
		}))
	}
	slog.SetDefault(logger)

	logger.Info("starting sidecar daemon",
		slog.Bool("development_mode", devMode),
		slog.String("db_path", *dbFlag),
		slog.String("config_path", *configFlag),
		slog.Int("port", *portFlag),
	)

	// 3. Bootstrap Persistence (SQLite) & Security
	dbManager, err := sqlite.NewDBManager(*dbFlag)
	if err != nil {
		logger.Error("database connection failed", slog.String("error", err.Error()))
		return 1
	}
	defer dbManager.Close()

	encryptor, err := security.NewAESSecretEncryptor()
	if err != nil {
		logger.Error("secret encryptor initialization failed", slog.String("error", err.Error()))
		return 1
	}

	sessionRepo := sqlite.NewSessionRepository(dbManager.SQLDB())
	providerRepo := sqlite.NewLLMProviderRepository(dbManager.SQLDB(), encryptor)
	modelRepo := sqlite.NewLLMModelRepository(dbManager.SQLDB())
	mcpRepo := sqlite.NewMCPServerRepository(dbManager.SQLDB()).WithEncryptor(encryptor)
	telemetryRepo := sqlite.NewTelemetryRepository(dbManager.SQLDB())
	ragRepo := sqlite.NewRAGRepository(dbManager.SQLDB())
	approvalRepo := sqlite.NewToolApprovalRepository(dbManager.SQLDB())
	securityRepo := sqlite.NewSecurityRepository(dbManager.SQLDB())
	standardTools := tools.NewStandardExecutor()

	configLoader := config.NewFileConfigLoader(*configFlag)
	serverMgr := mcp.NewServerManager(mcpRepo)
	llmClient := llm.NewClient()
	approvalRegistry := rpc.NewApprovalRegistry()

	// 4. Bootstrap Core Use Cases
	archiveUseCase := usecase.NewArchiveChatSessionUseCase(sessionRepo, providerRepo, llmClient, ragRepo)
	syncUseCase := usecase.NewSynchronizeConfigurationUseCase(configLoader, mcpRepo, providerRepo, serverMgr)
	manageMCPUseCase := usecase.NewManageMCPServerUseCase(mcpRepo, serverMgr, providerRepo, configLoader)
	createSessionUseCase := usecase.NewCreateSessionUseCase(sessionRepo)
	deleteSessionUseCase := usecase.NewDeleteSessionUseCase(sessionRepo, ragRepo)
	manageLLMUseCase := usecase.NewManageLLMUseCase(providerRepo, modelRepo)
	workflowUseCase, err := usecase.NewExecuteAgentWorkflowUseCase(usecase.WorkflowDeps{
		Sessions:      sessionRepo,
		Providers:     providerRepo,
		Telemetry:     telemetryRepo,
		LLM:           llmClient,
		Models:        modelRepo,
		MCPExecutor:   serverMgr,
		MCPTools:      serverMgr,
		RAG:           ragRepo,
		Approvals:     approvalRepo,
		ApprovalGate:  approvalRegistry,
		Security:      securityRepo,
		StandardTools: standardTools,
	})
	if err != nil {
		logger.Error("workflow initialization failed", slog.String("error", err.Error()))
		return 1
	}

	// 5. Run Initial Configuration Synchronization
	logger.Info("loading configurations and synchronizing...")
	initCtx, initCancel := context.WithTimeout(context.Background(), 15*time.Second)
	if err := syncUseCase.Execute(initCtx); err != nil {
		initCancel()
		logger.Error("configuration synchronization failed", slog.String("error", err.Error()))
		return 1
	}
	initCancel()
	logger.Info("initial configuration sync completed successfully")

	// 6. Start Loopback gRPC Listener
	lisAddr := fmt.Sprintf("127.0.0.1:%d", *portFlag)
	lis, err := net.Listen("tcp", lisAddr)
	if err != nil {
		logger.Error("failed to bind to localhost loopback", slog.String("address", lisAddr), slog.String("error", err.Error()))
		return 1
	}

	// Written only after the port is bound, so a second daemon that fails to bind never
	// overwrites the token of the instance already serving clients.
	authToken, err := security.GenerateAuthToken()
	if err != nil {
		logger.Error("failed to generate gRPC auth token", slog.String("error", err.Error()))
		return 1
	}
	if err := security.WriteAuthToken(*tokenFileFlag, authToken); err != nil {
		logger.Error("failed to write gRPC auth token", slog.String("path", *tokenFileFlag), slog.String("error", err.Error()))
		return 1
	}

	grpcServer := grpc.NewServer(
		// Logging is outermost so it records the codes.Internal a recovered panic turns into.
		grpc.ChainUnaryInterceptor(rpc.UnaryLoggingInterceptor(logger), rpc.UnaryRecoveryInterceptor(logger), rpc.UnaryAuthInterceptor(authToken)),
		grpc.ChainStreamInterceptor(rpc.StreamLoggingInterceptor(logger), rpc.StreamRecoveryInterceptor(logger), rpc.StreamAuthInterceptor(authToken)),
	)
	rpcServer := rpc.NewServerWithConfig(rpc.ServerConfig{
		SessionRepo:          sessionRepo,
		ProviderRepo:         providerRepo,
		ModelRepo:            modelRepo,
		MCPRepo:              mcpRepo,
		TelemetryRepo:        telemetryRepo,
		RAGRepo:              ragRepo,
		ApprovalRepo:         approvalRepo,
		ApprovalRegistry:     approvalRegistry,
		SecurityRepo:         securityRepo,
		ArchiveUseCase:       archiveUseCase,
		SyncUseCase:          syncUseCase,
		WorkflowUseCase:      workflowUseCase,
		ManageMCPUseCase:     manageMCPUseCase,
		CreateSessionUseCase: createSessionUseCase,
		DeleteSessionUseCase: deleteSessionUseCase,
		ManageLLMUseCase:     manageLLMUseCase,
		MCPManager:           serverMgr,
	})
	pb.RegisterDaemonServiceServer(grpcServer, rpcServer)

	// 7. Serve until a termination signal arrives or the server fails, then shut down in order:
	// gRPC (bounded), MCP children, token file; the database closes last via its defer. This used
	// to run in a signal goroutine racing main: either MCP children were orphaned or its os.Exit
	// skipped closing the database.
	sigChan := make(chan os.Signal, 1)
	signal.Notify(sigChan, syscall.SIGINT, syscall.SIGTERM)
	serveErr := make(chan error, 1)
	go func() { serveErr <- grpcServer.Serve(lis) }()
	logger.Info("gRPC loopback listening", slog.String("address", lisAddr))

	exitCode := 0
	select {
	case sig := <-sigChan:
		logger.Info("received termination signal, initiating graceful shutdown", slog.String("signal", sig.String()))
	case err := <-serveErr:
		if err != nil {
			logger.Error("server execution failed", slog.String("error", err.Error()))
			exitCode = 1
		}
	}

	shutdownGRPC(grpcServer, grpcShutdownTimeout, logger)
	stopMCPServers(serverMgr, logger)
	removeAuthToken(*tokenFileFlag, authToken, logger)
	logger.Info("sidecar shutdown completed")
	return exitCode
}
