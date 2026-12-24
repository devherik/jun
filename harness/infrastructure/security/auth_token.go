// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package security

import (
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"os"
	"path/filepath"
)

// DefaultAuthTokenPath returns the standard location of the daemon's per-boot gRPC token
// (~/.jun_daemon_token), next to the .jun_master_key file. The Flutter client reads it from there.
func DefaultAuthTokenPath() string {
	homeDir, err := os.UserHomeDir()
	if err != nil {
		homeDir = "."
	}
	return filepath.Join(homeDir, ".jun_daemon_token")
}

// GenerateAuthToken returns a random 256-bit token, hex-encoded.
func GenerateAuthToken() (string, error) {
	b := make([]byte, 32)
	if _, err := rand.Read(b); err != nil {
		return "", fmt.Errorf("failed to generate auth token: %w", err)
	}
	return hex.EncodeToString(b), nil
}

// WriteAuthToken atomically replaces the token file with owner-only (0600) permissions.
func WriteAuthToken(path, token string) error {
	dir := filepath.Dir(path)
	tmpFile, err := os.CreateTemp(dir, ".jun_daemon_token-*.tmp")
	if err != nil {
		return fmt.Errorf("failed to create temp token file: %w", err)
	}
	tmpName := tmpFile.Name()

	// CreateTemp already uses 0600; Chmod keeps the guarantee explicit and umask-independent.
	if err := tmpFile.Chmod(0600); err != nil {
		_ = tmpFile.Close()
		_ = os.Remove(tmpName)
		return fmt.Errorf("failed to set token file permissions: %w", err)
	}
	if _, err := tmpFile.WriteString(token); err != nil {
		_ = tmpFile.Close()
		_ = os.Remove(tmpName)
		return fmt.Errorf("failed to write token file: %w", err)
	}
	if err := tmpFile.Close(); err != nil {
		_ = os.Remove(tmpName)
		return fmt.Errorf("failed to close token file: %w", err)
	}
	if err := os.Rename(tmpName, path); err != nil {
		_ = os.Remove(tmpName)
		return fmt.Errorf("failed to replace token file: %w", err)
	}
	return nil
}
