// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"context"
	"errors"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/core/usecase"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

// ToStatus maps Go domain and use case sentinel errors to appropriate gRPC status errors.
func ToStatus(err error) error {
	if err == nil {
		return nil
	}

	// If already a gRPC status error, preserve code and message.
	if _, ok := status.FromError(err); ok {
		return err
	}

	switch {
	case errors.Is(err, domain.ErrSessionNotFound),
		errors.Is(err, domain.ErrProviderNotFound),
		errors.Is(err, domain.ErrModelNotFound),
		errors.Is(err, domain.ErrMcpServerNotFound):
		return status.Error(codes.NotFound, err.Error())

	case errors.Is(err, domain.ErrInvalidMaskedKey),
		errors.Is(err, domain.ErrPromptInjectionDetected),
		errors.Is(err, usecase.ErrInvalidWorkflowRequest):
		return status.Error(codes.InvalidArgument, err.Error())

	case errors.Is(err, domain.ErrTokenLimitExceeded):
		return status.Error(codes.ResourceExhausted, err.Error())

	case errors.Is(err, usecase.ErrSessionBusy):
		return status.Error(codes.Aborted, err.Error())

	case errors.Is(err, usecase.ErrMissingDependency):
		return status.Error(codes.FailedPrecondition, err.Error())

	case errors.Is(err, context.Canceled):
		return status.Error(codes.Canceled, err.Error())

	case errors.Is(err, context.DeadlineExceeded),
		errors.Is(err, usecase.ErrStreamTimeout):
		return status.Error(codes.DeadlineExceeded, err.Error())

	default:
		return status.Error(codes.Internal, err.Error())
	}
}
