// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite_test

import (
	"context"
	"encoding/json"
	"strings"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/infrastructure/persistence/sqlite"
	"github.com/devherik/jun-harness/infrastructure/security"
)

func newEncryptedMCPRepo(t *testing.T) (*sqlite.MCPServerRepository, *sqlite.DBManager) {
	t.Helper()
	manager := openProviderDB(t)
	enc, err := security.NewAESSecretEncryptorFromKey(masterKeyA)
	if err != nil {
		t.Fatalf("encryptor: %v", err)
	}
	return sqlite.NewMCPServerRepository(manager.SQLDB()).WithEncryptor(enc), manager
}

func saveMCPServer(t *testing.T, repo *sqlite.MCPServerRepository, name string, env, headers map[string]string) {
	t.Helper()
	if err := repo.SaveServer(context.Background(), &domain.MCPServer{
		Name: name, Transport: domain.TransportStdio, ExecutionPath: "node", Args: []string{"server.js"},
		Env: env, Headers: headers,
	}); err != nil {
		t.Fatalf("save %s: %v", name, err)
	}
}

// storedSecret returns the raw at-rest value of one env/header key.
func storedSecret(t *testing.T, manager *sqlite.DBManager, name, column, key string) string {
	t.Helper()
	var raw string
	// #nosec G202 -- column is a fixed test literal ("env" or "headers")
	if err := manager.SQLDB().QueryRow(`SELECT `+column+` FROM mcp_servers WHERE name = ?`, name).Scan(&raw); err != nil {
		t.Fatalf("read %s.%s: %v", name, column, err)
	}
	var m map[string]string
	if err := json.Unmarshal([]byte(raw), &m); err != nil {
		t.Fatalf("unmarshal %s.%s: %v", name, column, err)
	}
	return m[key]
}

// overwriteStored replaces a server's raw env/header column, simulating direct DB tampering.
func overwriteStored(t *testing.T, manager *sqlite.DBManager, name, column string, m map[string]string) {
	t.Helper()
	b, err := json.Marshal(m)
	if err != nil {
		t.Fatalf("marshal: %v", err)
	}
	// #nosec G202 -- column is a fixed test literal ("env" or "headers")
	if _, err := manager.SQLDB().Exec(`UPDATE mcp_servers SET `+column+` = ? WHERE name = ?`, string(b), name); err != nil {
		t.Fatalf("overwrite %s.%s: %v", name, column, err)
	}
}

func getMCPServer(t *testing.T, repo *sqlite.MCPServerRepository, name string) *domain.MCPServer {
	t.Helper()
	s, err := repo.GetServer(context.Background(), name)
	if err != nil {
		t.Fatalf("get %s: %v", name, err)
	}
	return s
}

func TestMCPServerRepository_SecretCopiedFromAnotherServerFailsClosed(t *testing.T) {
	repo, manager := newEncryptedMCPRepo(t)
	saveMCPServer(t, repo, "alpha", map[string]string{"TOKEN": "alpha-secret"}, nil)
	saveMCPServer(t, repo, "beta", map[string]string{"TOKEN": "beta-secret"}, nil)

	overwriteStored(t, manager, "beta", "env", map[string]string{"TOKEN": storedSecret(t, manager, "alpha", "env", "TOKEN")})
	logs := captureLogs(t)

	if got := getMCPServer(t, repo, "beta").Env["TOKEN"]; got != "" {
		t.Errorf("a ciphertext from another server must not decrypt, got %q", got)
	}
	if !strings.Contains(logs.String(), "failed to decrypt MCP server secret") {
		t.Errorf("expected the rejected secret to be logged, got logs %q", logs.String())
	}
	if got := getMCPServer(t, repo, "alpha").Env["TOKEN"]; got != "alpha-secret" {
		t.Errorf("the source server must still decrypt, got %q", got)
	}
}

func TestMCPServerRepository_SecretMovedToAnotherFieldOrKeyFailsClosed(t *testing.T) {
	repo, manager := newEncryptedMCPRepo(t)
	saveMCPServer(t, repo, "gamma",
		map[string]string{"API_KEY": "env-secret"},
		map[string]string{"Authorization": "Bearer header-secret"})

	headerCT := storedSecret(t, manager, "gamma", "headers", "Authorization")
	envCT := storedSecret(t, manager, "gamma", "env", "API_KEY")
	// Same server: header value moved into env, and env value moved under a different env key.
	overwriteStored(t, manager, "gamma", "env", map[string]string{"API_KEY": headerCT, "OTHER_KEY": envCT})

	got := getMCPServer(t, repo, "gamma")
	if got.Env["API_KEY"] != "" {
		t.Errorf("a header ciphertext must not decrypt as an env value, got %q", got.Env["API_KEY"])
	}
	if got.Env["OTHER_KEY"] != "" {
		t.Errorf("a ciphertext must not decrypt under a different key, got %q", got.Env["OTHER_KEY"])
	}
}

// Server names and keys are free-form: with a bare ":"-joined AAD, server "a:env" header "k" and
// server "a" env key "headers:k" would share an AAD, letting one decrypt as the other.
func TestMCPServerRepository_ColonInNameOrKeyDoesNotCollideAAD(t *testing.T) {
	repo, manager := newEncryptedMCPRepo(t)
	saveMCPServer(t, repo, "a:env", nil, map[string]string{"k": "victim-secret"})
	saveMCPServer(t, repo, "a", map[string]string{"headers:k": "placeholder"}, nil)

	overwriteStored(t, manager, "a", "env", map[string]string{"headers:k": storedSecret(t, manager, "a:env", "headers", "k")})

	if got := getMCPServer(t, repo, "a").Env["headers:k"]; got != "" {
		t.Errorf("AAD must be unambiguous across name/field/key boundaries, got %q", got)
	}
}

func TestMCPServerRepository_LegacyV1SecretStillDecrypts(t *testing.T) {
	repo, manager := newEncryptedMCPRepo(t)
	saveMCPServer(t, repo, "legacy", nil, nil)
	overwriteStored(t, manager, "legacy", "env", map[string]string{"TOKEN": sealLegacyV1(t, masterKeyA, "legacy-v1-secret")})

	if got := getMCPServer(t, repo, "legacy").Env["TOKEN"]; got != "legacy-v1-secret" {
		t.Errorf("expected the legacy v1 secret to decrypt, got %q", got)
	}
}
