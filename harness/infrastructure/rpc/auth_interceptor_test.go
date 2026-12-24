// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc_test

import (
	"context"
	"testing"

	"github.com/devherik/jun/harness/infrastructure/rpc"
	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/metadata"
	"google.golang.org/grpc/status"
)

const testAuthToken = "0123456789abcdef0123456789abcdef"

func incomingCtx(pairs ...string) context.Context {
	return metadata.NewIncomingContext(context.Background(), metadata.Pairs(pairs...))
}

func TestUnaryAuthInterceptor(t *testing.T) {
	tests := []struct {
		name     string
		token    string
		ctx      context.Context
		wantCode codes.Code
	}{
		{name: "valid token", token: testAuthToken, ctx: incomingCtx("authorization", "Bearer "+testAuthToken), wantCode: codes.OK},
		{name: "no metadata", token: testAuthToken, ctx: context.Background(), wantCode: codes.Unauthenticated},
		{name: "missing header", token: testAuthToken, ctx: incomingCtx("other", "x"), wantCode: codes.Unauthenticated},
		{name: "wrong token", token: testAuthToken, ctx: incomingCtx("authorization", "Bearer wrong"), wantCode: codes.Unauthenticated},
		{name: "missing bearer prefix", token: testAuthToken, ctx: incomingCtx("authorization", testAuthToken), wantCode: codes.Unauthenticated},
		{name: "empty configured token fails closed", token: "", ctx: incomingCtx("authorization", "Bearer "), wantCode: codes.Unauthenticated},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			called := false
			handler := func(ctx context.Context, req any) (any, error) {
				called = true
				return "ok", nil
			}

			_, err := rpc.UnaryAuthInterceptor(tt.token)(tt.ctx, nil, &grpc.UnaryServerInfo{FullMethod: "/test/Method"}, handler)

			if got := status.Code(err); got != tt.wantCode {
				t.Fatalf("expected code %v, got %v (err: %v)", tt.wantCode, got, err)
			}
			if called != (tt.wantCode == codes.OK) {
				t.Errorf("handler called = %v, want %v", called, tt.wantCode == codes.OK)
			}
		})
	}
}

func TestStreamAuthInterceptor(t *testing.T) {
	tests := []struct {
		name     string
		ctx      context.Context
		wantCode codes.Code
	}{
		{name: "valid token", ctx: incomingCtx("authorization", "Bearer "+testAuthToken), wantCode: codes.OK},
		{name: "wrong token", ctx: incomingCtx("authorization", "Bearer wrong"), wantCode: codes.Unauthenticated},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			called := false
			handler := func(srv any, stream grpc.ServerStream) error {
				called = true
				return nil
			}

			err := rpc.StreamAuthInterceptor(testAuthToken)(nil, &dummyServerStream{ctx: tt.ctx}, &grpc.StreamServerInfo{FullMethod: "/test/Stream"}, handler)

			if got := status.Code(err); got != tt.wantCode {
				t.Fatalf("expected code %v, got %v (err: %v)", tt.wantCode, got, err)
			}
			if called != (tt.wantCode == codes.OK) {
				t.Errorf("handler called = %v, want %v", called, tt.wantCode == codes.OK)
			}
		})
	}
}
