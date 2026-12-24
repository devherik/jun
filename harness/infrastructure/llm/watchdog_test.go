// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package llm

import (
	"bytes"
	"errors"
	"io"
	"sync"
	"testing"
	"time"
)

// blockingPipeReader simulates an io.ReadCloser that yields initial data and then blocks indefinitely.
type blockingPipeReader struct {
	mu     sync.Mutex
	closed bool
	data   []byte
	notify chan struct{}
}

func newBlockingPipeReader(initialData []byte) *blockingPipeReader {
	return &blockingPipeReader{
		data:   initialData,
		notify: make(chan struct{}),
	}
}

func (r *blockingPipeReader) Read(p []byte) (int, error) {
	r.mu.Lock()
	if r.closed {
		r.mu.Unlock()
		return 0, io.ErrClosedPipe
	}
	if len(r.data) > 0 {
		n := copy(p, r.data)
		r.data = r.data[n:]
		r.mu.Unlock()
		return n, nil
	}
	notify := r.notify
	r.mu.Unlock()

	// Block until closed
	<-notify
	return 0, io.ErrClosedPipe
}

func (r *blockingPipeReader) Close() error {
	r.mu.Lock()
	defer r.mu.Unlock()
	if !r.closed {
		r.closed = true
		close(r.notify)
	}
	return nil
}

func TestInactivityReader_NormalStreamReadsToEOF(t *testing.T) {
	content := []byte("hello from llm streaming chunks")
	raw := io.NopCloser(bytes.NewReader(content))

	reader := NewInactivityReader(raw, 500*time.Millisecond)
	defer reader.Close()

	buf, err := io.ReadAll(reader)
	if err != nil {
		t.Fatalf("unexpected error reading stream: %v", err)
	}
	if !bytes.Equal(buf, content) {
		t.Fatalf("expected %q, got %q", string(content), string(buf))
	}
}

func TestInactivityReader_StalledStreamAbortsWithTimeout(t *testing.T) {
	pipe := newBlockingPipeReader([]byte("first token"))
	watchdog := NewInactivityReader(pipe, 50*time.Millisecond)
	defer watchdog.Close()

	buf := make([]byte, 64)
	n, err := watchdog.Read(buf)
	if err != nil {
		t.Fatalf("unexpected error on first read: %v", err)
	}
	if string(buf[:n]) != "first token" {
		t.Fatalf("expected 'first token', got %q", string(buf[:n]))
	}

	// Second read should block and time out after 50ms
	start := time.Now()
	_, err = watchdog.Read(buf)
	elapsed := time.Since(start)

	if err == nil {
		t.Fatal("expected inactivity timeout error, got nil")
	}
	if !errors.Is(err, ErrStreamTimeout) {
		t.Fatalf("expected ErrStreamTimeout, got: %v", err)
	}
	if elapsed > 300*time.Millisecond {
		t.Fatalf("expected timeout in ~50ms, took %v", elapsed)
	}
}

func TestInactivityReader_ResetsOnContinuousData(t *testing.T) {
	pr, pw := io.Pipe()
	watchdog := NewInactivityReader(pr, 100*time.Millisecond)
	defer watchdog.Close()

	// Emit chunks every 30ms for 150ms (total time > 100ms watchdog timeout)
	go func() {
		defer pw.Close()
		for i := 0; i < 5; i++ {
			time.Sleep(30 * time.Millisecond)
			_, _ = pw.Write([]byte("chunk "))
		}
	}()

	buf, err := io.ReadAll(watchdog)
	if err != nil {
		t.Fatalf("stream timed out despite regular data emission: %v", err)
	}
	if string(buf) != "chunk chunk chunk chunk chunk " {
		t.Fatalf("unexpected stream content: %q", string(buf))
	}
}
