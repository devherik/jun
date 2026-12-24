// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
	"github.com/devherik/jun-harness/infrastructure/rpc/pb"
	"google.golang.org/protobuf/types/known/timestamppb"
)

func mapSessionToPb(s *domain.ChatSession) *pb.ChatSession {
	return &pb.ChatSession{
		Id:                   s.ID,
		Title:                s.Title,
		CreatedAt:            timestamppb.New(s.CreatedAt),
		SystemPromptOverride: s.SystemPromptOverride,
	}
}

func mapMessageToPb(m *domain.Message) *pb.Message {
	return &pb.Message{
		Id:        m.ID,
		SessionId: m.SessionID,
		Sender:    string(m.Sender),
		Content:   m.Content,
		CreatedAt: timestamppb.New(m.CreatedAt),
	}
}

// apiKeyMaskChar marks a masked API key. It never appears in real provider keys, so a key
// containing it can only have come from maskAPIKey.
const apiKeyMaskChar = "•"

// maskAPIKey hides a stored API key before it crosses the gRPC boundary, delegating to usecase.MaskAPIKey.
func maskAPIKey(key string) string {
	return usecase.MaskAPIKey(key)
}

func mapProviderToPb(p *domain.LLMProviderConfig) *pb.LLMProviderConfig {
	return &pb.LLMProviderConfig{
		Id:       p.ID,
		Provider: string(p.Provider),
		ApiKey:   maskAPIKey(p.APIKey),
		BaseUrl:  p.BaseURL,
		IsActive: p.IsActive,
	}
}

func mapModelToPb(m *domain.LLMModel) *pb.LLMModel {
	return &pb.LLMModel{
		Id:          m.ID,
		ProviderId:  m.ProviderID,
		ModelName:   m.ModelName,
		DisplayName: m.DisplayName,
		IsActive:    m.IsActive,
	}
}

func mapServerToPb(s *domain.MCPServer) *pb.MCPServer {
	return &pb.MCPServer{
		Name:          s.Name,
		Transport:     string(s.Transport),
		ExecutionPath: s.ExecutionPath,
		Args:          s.Args,
		Env:           maskStringMap(s.Env),
		Headers:       maskStringMap(s.Headers),
		IsActive:      s.IsActive,
		TrustStatus:   string(s.TrustStatus),
	}
}

func maskStringMap(m map[string]string) map[string]string {
	if len(m) == 0 {
		return nil
	}
	out := make(map[string]string, len(m))
	for k, v := range m {
		out[k] = maskAPIKey(v)
	}
	return out
}

func mapLLMCallToPb(c *domain.LLMCallTelemetry) *pb.LLMCallTelemetry {
	return &pb.LLMCallTelemetry{
		Id:               c.ID,
		SessionId:        c.SessionID,
		Model:            c.Model,
		PromptTokens:     safeInt32(c.PromptTokens),
		CompletionTokens: safeInt32(c.CompletionTokens),
		TotalTokens:      safeInt32(c.TotalTokens),
		DurationMs:       c.DurationMs,
		CreatedAt:        timestamppb.New(c.CreatedAt),
	}
}

func mapToolCallToPb(t *domain.ToolCallTelemetry) *pb.ToolCallTelemetry {
	return &pb.ToolCallTelemetry{
		Id:         t.ID,
		SessionId:  t.SessionID,
		LlmCallId:  t.LLMCallID,
		ToolName:   t.ToolName,
		Arguments:  t.Arguments,
		Status:     string(t.Status),
		DurationMs: t.DurationMs,
		CreatedAt:  timestamppb.New(t.CreatedAt),
	}
}

func mapSecuritySettingsToPb(s *domain.SecuritySettings) *pb.SecuritySettings {
	if s == nil {
		s = domain.DefaultSecuritySettings()
	}
	return &pb.SecuritySettings{
		SandboxMode:         string(s.SandboxMode),
		SandboxPath:         s.SandboxPath,
		AllowFileTools:      s.AllowFileTools,
		AllowTerminalTool:   s.AllowTerminalTool,
		RequireTerminalHitl: s.RequireTerminalHITL,
	}
}

func mapPbToSecuritySettings(p *pb.SecuritySettings) *domain.SecuritySettings {
	if p == nil {
		return domain.DefaultSecuritySettings()
	}
	mode := domain.SandboxMode(p.SandboxMode)
	if mode == "" {
		mode = domain.SandboxModeSandboxed
	}
	return &domain.SecuritySettings{
		SandboxMode:         mode,
		SandboxPath:         p.SandboxPath,
		AllowFileTools:      p.AllowFileTools,
		AllowTerminalTool:   p.AllowTerminalTool,
		RequireTerminalHITL: p.RequireTerminalHitl,
	}
}

func mapSafeCommandToPb(sc *domain.SafeCommand) *pb.SafeCommand {
	return &pb.SafeCommand{
		Id:        sc.ID,
		Pattern:   sc.Pattern,
		CreatedAt: timestamppb.New(sc.CreatedAt),
	}
}
