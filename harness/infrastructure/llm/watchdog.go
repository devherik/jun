// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package llm

import (
	"io"
	"sync"
	"time"

	"github.com/devherik/jun/harness/core/usecase"
)

// DefaultInactivityTimeout is the maximum duration an LLM streaming response may remain idle
// without yielding any bytes before the connection is aborted.
const DefaultInactivityTimeout = 30 * time.Second

// ErrStreamTimeout is returned when an LLM streaming response stalls with no data received
// for longer than the inactivity timeout threshold.
var ErrStreamTimeout = usecase.ErrStreamTimeout

// InactivityReader wraps an io.ReadCloser and resets an inactivity timer every time data is read.
// If no data is read for longer than the specified duration, it closes the underlying stream and
// subsequent/in-flight reads fail with ErrStreamTimeout.
type InactivityReader struct {
	rc       io.ReadCloser
	timeout  time.Duration
	timer    *time.Timer
	mu       sync.Mutex
	timedOut bool
	closed   bool
	rcClosed bool
}

// NewInactivityReader creates a new InactivityReader. If timeout <= 0, the reader performs no timeout checks.
func NewInactivityReader(rc io.ReadCloser, timeout time.Duration) *InactivityReader {
	r := &InactivityReader{
		rc:      rc,
		timeout: timeout,
	}
	if timeout > 0 {
		r.timer = time.AfterFunc(timeout, r.onTimeout)
	}
	return r
}

func (r *InactivityReader) onTimeout() {
	r.mu.Lock()
	if r.closed {
		r.mu.Unlock()
		return
	}
	r.timedOut = true
	r.rcClosed = true
	r.mu.Unlock()

	// Closing the underlying ReadCloser unblocks any pending Read() call.
	_ = r.rc.Close()
}

func (r *InactivityReader) Read(p []byte) (int, error) {
	r.mu.Lock()
	if r.timedOut {
		r.mu.Unlock()
		return 0, ErrStreamTimeout
	}
	if r.closed {
		r.mu.Unlock()
		return 0, io.ErrClosedPipe
	}
	r.mu.Unlock()

	n, err := r.rc.Read(p)

	r.mu.Lock()
	defer r.mu.Unlock()

	if r.timedOut {
		return n, ErrStreamTimeout
	}

	if n > 0 && r.timer != nil && !r.closed {
		r.timer.Reset(r.timeout)
	}

	return n, err
}

func (r *InactivityReader) Close() error {
	r.mu.Lock()
	defer r.mu.Unlock()

	if r.closed {
		return nil
	}
	r.closed = true
	if r.timer != nil {
		r.timer.Stop()
	}

	if !r.rcClosed {
		r.rcClosed = true
		return r.rc.Close()
	}
	return nil
}
