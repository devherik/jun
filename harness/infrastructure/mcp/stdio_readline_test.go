// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp

import (
	"bufio"
	"errors"
	"io"
	"strings"
	"testing"
)

func TestReadLine(t *testing.T) {
	input := "short\n" + strings.Repeat("z", 100) + "\nnext\nlast-without-newline"
	// A tiny bufio buffer forces the ErrBufferFull path for every non-trivial line.
	r := bufio.NewReaderSize(strings.NewReader(input), 16)

	expect := func(want string, wantErr error) {
		t.Helper()
		got, err := readLine(r, 50)
		if !errors.Is(err, wantErr) {
			t.Fatalf("readLine error = %v, want %v", err, wantErr)
		}
		if wantErr == nil && string(got) != want {
			t.Fatalf("readLine = %q, want %q", got, want)
		}
	}

	expect("short", nil)
	expect("", errStdioLineTooLong) // 100 bytes > limit 50: discarded, not fatal
	expect("next", nil)             // the reader resynced on the following message
	expect("last-without-newline", nil)
	expect("", io.EOF)
}

func TestReadLine_ExactlyAtLimitAndCRLF(t *testing.T) {
	r := bufio.NewReaderSize(strings.NewReader(strings.Repeat("a", 50)+"\r\n"), 16)
	got, err := readLine(r, 50)
	if err != nil || len(got) != 50 {
		t.Fatalf("a line of exactly the limit must be accepted, got %d bytes, err %v", len(got), err)
	}
}
