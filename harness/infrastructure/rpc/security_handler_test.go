// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc_test

import (
	"context"
	"net"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/infrastructure/rpc"
	"github.com/devherik/jun/harness/infrastructure/rpc/pb"
	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/credentials/insecure"
	"google.golang.org/grpc/status"
)

type mockSecurityRepo struct {
	settings     *domain.SecuritySettings
	safeCommands []*domain.SafeCommand
}

func (m *mockSecurityRepo) GetSecuritySettings(ctx context.Context) (*domain.SecuritySettings, error) {
	if m.settings == nil {
		m.settings = domain.DefaultSecuritySettings()
	}
	return m.settings, nil
}

func (m *mockSecurityRepo) SaveSecuritySettings(ctx context.Context, s *domain.SecuritySettings) error {
	m.settings = s
	return nil
}

func (m *mockSecurityRepo) ListSafeCommands(ctx context.Context) ([]*domain.SafeCommand, error) {
	return m.safeCommands, nil
}

func (m *mockSecurityRepo) AddSafeCommand(ctx context.Context, pattern string) (*domain.SafeCommand, error) {
	cmd := &domain.SafeCommand{
		ID:      "cmd-1",
		Pattern: pattern,
	}
	m.safeCommands = append(m.safeCommands, cmd)
	return cmd, nil
}

func (m *mockSecurityRepo) DeleteSafeCommand(ctx context.Context, id string) error {
	var rem []*domain.SafeCommand
	for _, c := range m.safeCommands {
		if c.ID != id {
			rem = append(rem, c)
		}
	}
	m.safeCommands = rem
	return nil
}

func TestGrpcServer_SecurityAndSandboxOperations(t *testing.T) {
	secRepo := &mockSecurityRepo{}

	lis, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("failed to listen: %v", err)
	}
	defer lis.Close()

	grpcServer := grpc.NewServer()
	srv := rpc.NewServerWithConfig(rpc.ServerConfig{
		SecurityRepo: secRepo,
	})
	pb.RegisterDaemonServiceServer(grpcServer, srv)

	go func() {
		_ = grpcServer.Serve(lis)
	}()
	defer grpcServer.GracefulStop()

	conn, err := grpc.NewClient(lis.Addr().String(), grpc.WithTransportCredentials(insecure.NewCredentials()))
	if err != nil {
		t.Fatalf("failed to dial: %v", err)
	}
	defer conn.Close()

	client := pb.NewDaemonServiceClient(conn)
	ctx := context.Background()

	// 1. Get default settings
	getResp, err := client.GetSecuritySettings(ctx, &pb.Empty{})
	if err != nil {
		t.Fatalf("GetSecuritySettings failed: %v", err)
	}
	if getResp.SandboxMode != "SANDBOXED" {
		t.Errorf("expected SANDBOXED mode, got %s", getResp.SandboxMode)
	}
	if !getResp.AllowFileTools {
		t.Errorf("expected AllowFileTools to be true")
	}

	// 2. Update settings
	updateResp, err := client.UpdateSecuritySettings(ctx, &pb.UpdateSecuritySettingsRequest{
		Settings: &pb.SecuritySettings{
			SandboxMode:         "FREE",
			SandboxPath:         "/workspace",
			AllowFileTools:      true,
			AllowTerminalTool:   true,
			RequireTerminalHitl: false,
		},
	})
	if err != nil {
		t.Fatalf("UpdateSecuritySettings failed: %v", err)
	}
	if updateResp.SandboxMode != "FREE" || updateResp.SandboxPath != "/workspace" || updateResp.RequireTerminalHitl {
		t.Errorf("unexpected updated settings: %+v", updateResp)
	}

	// 3. Add safe command
	addCmdResp, err := client.AddSafeCommand(ctx, &pb.AddSafeCommandRequest{
		Pattern: "git status",
	})
	if err != nil {
		t.Fatalf("AddSafeCommand failed: %v", err)
	}
	if addCmdResp.Pattern != "git status" {
		t.Errorf("expected pattern 'git status', got %s", addCmdResp.Pattern)
	}

	// 4. List safe commands
	listCmdsResp, err := client.ListSafeCommands(ctx, &pb.Empty{})
	if err != nil {
		t.Fatalf("ListSafeCommands failed: %v", err)
	}
	if len(listCmdsResp.Commands) != 1 || listCmdsResp.Commands[0].Pattern != "git status" {
		t.Errorf("unexpected list commands: %+v", listCmdsResp.Commands)
	}

	// 5. Delete safe command
	_, err = client.DeleteSafeCommand(ctx, &pb.DeleteSafeCommandRequest{
		Id: "cmd-1",
	})
	if err != nil {
		t.Fatalf("DeleteSafeCommand failed: %v", err)
	}

	listAfterDelete, err := client.ListSafeCommands(ctx, &pb.Empty{})
	if err != nil {
		t.Fatalf("ListSafeCommands after delete failed: %v", err)
	}
	if len(listAfterDelete.Commands) != 0 {
		t.Errorf("expected 0 safe commands after delete, got %d", len(listAfterDelete.Commands))
	}
}

func TestSecurityHandler_AddSafeCommandRejectsShellControl(t *testing.T) {
	repo := &mockSecurityRepo{}
	handler := rpc.NewSecurityHandler(repo)

	for _, pattern := range []string{"git status; rm -rf ~", "ls | sh", "echo $(id)", "   "} {
		_, err := handler.AddSafeCommand(context.Background(), &pb.AddSafeCommandRequest{Pattern: pattern})
		if status.Code(err) != codes.InvalidArgument {
			t.Errorf("AddSafeCommand(%q): expected InvalidArgument, got %v", pattern, err)
		}
	}
	if len(repo.safeCommands) != 0 {
		t.Errorf("expected no unsafe pattern to be stored, got %d", len(repo.safeCommands))
	}

	if _, err := handler.AddSafeCommand(context.Background(), &pb.AddSafeCommandRequest{Pattern: "git status"}); err != nil {
		t.Fatalf("expected valid pattern to be stored, got %v", err)
	}
}
