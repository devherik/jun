// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package rpc

import (
	"testing"

	"google.golang.org/grpc"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/infrastructure/rpc/pb"
)

// recordingServerStream captures sent workflow events; the embedded ServerStream is nil because
// only Send is exercised.
type recordingServerStream struct {
	grpc.ServerStream
	sent []*pb.WorkflowResponse
}

func (s *recordingServerStream) Send(resp *pb.WorkflowResponse) error {
	s.sent = append(s.sent, resp)
	return nil
}

func TestGrpcWorkflowStream_ToolCompleteCarriesStatusOnTheWire(t *testing.T) {
	for _, status := range []domain.ToolCallStatus{
		domain.StatusSuccess, domain.StatusFailure, domain.StatusTimeout, domain.StatusRejected,
	} {
		t.Run(string(status), func(t *testing.T) {
			rec := &recordingServerStream{}
			stream := &grpcWorkflowStream{grpcStream: rec}

			if err := stream.OnToolComplete("read_file", "out", status, 42); err != nil {
				t.Fatalf("OnToolComplete: %v", err)
			}

			if len(rec.sent) != 1 {
				t.Fatalf("expected one event, got %d", len(rec.sent))
			}
			ev := rec.sent[0].GetToolComplete()
			if ev == nil || ev.GetToolName() != "read_file" || ev.GetResult() != "out" ||
				ev.GetDurationMs() != 42 || ev.GetStatus() != string(status) {
				t.Errorf("expected ToolCompleteEvent{read_file, out, 42, %s}, got %+v", status, ev)
			}
		})
	}
}
