// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc_test

import (
	"context"
	"errors"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
	"github.com/devherik/jun-harness/infrastructure/rpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

func TestToStatus_Mapping(t *testing.T) {
	customErr := errors.New("custom error")

	tests := []struct {
		name     string
		err      error
		wantCode codes.Code
	}{
		{
			name:     "nil error returns nil",
			err:      nil,
			wantCode: codes.OK,
		},
		{
			name:     "existing status error is preserved",
			err:      status.Error(codes.PermissionDenied, "forbidden"),
			wantCode: codes.PermissionDenied,
		},
		{
			name:     "ErrSessionNotFound maps to NotFound",
			err:      domain.ErrSessionNotFound,
			wantCode: codes.NotFound,
		},
		{
			name:     "ErrProviderNotFound maps to NotFound",
			err:      domain.ErrProviderNotFound,
			wantCode: codes.NotFound,
		},
		{
			name:     "ErrModelNotFound maps to NotFound",
			err:      domain.ErrModelNotFound,
			wantCode: codes.NotFound,
		},
		{
			name:     "ErrMcpServerNotFound maps to NotFound",
			err:      domain.ErrMcpServerNotFound,
			wantCode: codes.NotFound,
		},
		{
			name:     "ErrInvalidMaskedKey maps to InvalidArgument",
			err:      domain.ErrInvalidMaskedKey,
			wantCode: codes.InvalidArgument,
		},
		{
			name:     "ErrPromptInjectionDetected maps to InvalidArgument",
			err:      domain.ErrPromptInjectionDetected,
			wantCode: codes.InvalidArgument,
		},
		{
			name:     "ErrTokenLimitExceeded maps to ResourceExhausted",
			err:      domain.ErrTokenLimitExceeded,
			wantCode: codes.ResourceExhausted,
		},
		{
			name:     "ErrSessionBusy maps to Aborted",
			err:      usecase.ErrSessionBusy,
			wantCode: codes.Aborted,
		},
		{
			name:     "ErrInvalidWorkflowRequest maps to InvalidArgument",
			err:      usecase.ErrInvalidWorkflowRequest,
			wantCode: codes.InvalidArgument,
		},
		{
			name:     "ErrMissingDependency maps to FailedPrecondition",
			err:      usecase.ErrMissingDependency,
			wantCode: codes.FailedPrecondition,
		},
		{
			name:     "context.Canceled maps to Canceled",
			err:      context.Canceled,
			wantCode: codes.Canceled,
		},
		{
			name:     "context.DeadlineExceeded maps to DeadlineExceeded",
			err:      context.DeadlineExceeded,
			wantCode: codes.DeadlineExceeded,
		},
		{
			name:     "unknown generic error maps to Internal",
			err:      customErr,
			wantCode: codes.Internal,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := rpc.ToStatus(tt.err)
			if tt.err == nil {
				if got != nil {
					t.Fatalf("expected nil, got %v", got)
				}
				return
			}
			st, ok := status.FromError(got)
			if !ok {
				t.Fatalf("expected gRPC status error, got %v", got)
			}
			if st.Code() != tt.wantCode {
				t.Errorf("expected code %v, got %v (err: %v)", tt.wantCode, st.Code(), got)
			}
		})
	}
}
