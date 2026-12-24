// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

import (
	"errors"
	"slices"
	"strings"
)

// ErrUnsafeCommandPattern is returned when a safe-command pattern contains shell control characters.
var ErrUnsafeCommandPattern = errors.New("safe command pattern must not contain shell control characters (; & | ` $ < > ( ) or line breaks)")

// shellControlChars are the characters that let a single command line chain, substitute or
// redirect into other commands under `sh -c` / `cmd.exe /C`.
const shellControlChars = ";&|`$<>()\n\r"

// ContainsShellControl reports whether command contains characters that could turn it into more
// than the single command it appears to be (chaining, substitution, piping, redirection).
func ContainsShellControl(command string) bool {
	return strings.ContainsAny(command, shellControlChars)
}

// ValidateSafeCommandPattern checks that a pattern can be safely stored in the allowlist.
func ValidateSafeCommandPattern(pattern string) error {
	if strings.TrimSpace(pattern) == "" {
		return errors.New("safe command pattern cannot be empty")
	}
	if ContainsShellControl(pattern) {
		return ErrUnsafeCommandPattern
	}
	return nil
}

// IsCommandAllowlisted reports whether command may run without human approval because it matches
// a safe-command pattern exactly or as a prefix followed by arguments ("git status" allows
// "git status --short").
//
// Terminal commands run through a shell, so a prefix match alone is not enough: "git status; rm -rf ~"
// starts with an allowed pattern. Any command containing shell control characters therefore always
// requires approval, regardless of the allowlist.
func IsCommandAllowlisted(command string, safeCommands []*SafeCommand) bool {
	cmd := strings.TrimSpace(command)
	if cmd == "" || ContainsShellControl(cmd) {
		return false
	}
	return slices.ContainsFunc(safeCommands, func(sc *SafeCommand) bool {
		if sc == nil {
			return false
		}
		pattern := strings.TrimSpace(sc.Pattern)
		if pattern == "" || ContainsShellControl(pattern) {
			return false
		}
		return cmd == pattern || strings.HasPrefix(cmd, pattern+" ")
	})
}
