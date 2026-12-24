// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite_test

import (
	"context"
	"database/sql"
	"path/filepath"
	"strings"
	"testing"

	"github.com/devherik/jun-harness/core/domain"
	"github.com/devherik/jun-harness/infrastructure/persistence/sqlite"
)

// legacySchema is the subset of the pre-versioning schema (user_version 0) that the migrations
// must upgrade in place: mcp_servers without trust_status and tool_approvals without EXPIRED.
const legacySchema = `
CREATE TABLE chat_sessions (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    title TEXT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    system_prompt_override TEXT NOT NULL DEFAULT ''
);
CREATE TABLE mcp_servers (
    name TEXT PRIMARY KEY NOT NULL,
    transport TEXT NOT NULL CHECK(transport IN ('STDIO', 'SSE')),
    execution_path TEXT NOT NULL DEFAULT '',
    args TEXT NOT NULL DEFAULT '[]',
    is_active INTEGER NOT NULL CHECK(is_active IN (0, 1)) DEFAULT 0
);
CREATE TABLE tool_approvals (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    session_id TEXT NOT NULL,
    mcp_server_name TEXT NOT NULL,
    tool_name TEXT NOT NULL,
    arguments TEXT NOT NULL,
    status TEXT NOT NULL CHECK(status IN ('PENDING', 'APPROVED', 'REJECTED')) DEFAULT 'PENDING',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(session_id) REFERENCES chat_sessions(id) ON DELETE CASCADE
);
INSERT INTO chat_sessions (id, title) VALUES ('11111111-1111-1111-1111-111111111111', 'Legacy');
INSERT INTO mcp_servers (name, transport, execution_path, is_active) VALUES ('legacy-fs', 'STDIO', 'npx', 1);
INSERT INTO tool_approvals (id, session_id, mcp_server_name, tool_name, arguments, status)
VALUES ('22222222-2222-2222-2222-222222222222', '11111111-1111-1111-1111-111111111111', 'legacy-fs', 'read', '{}', 'APPROVED');
`

func createLegacyDB(t *testing.T) string {
	t.Helper()
	path := filepath.Join(t.TempDir(), "legacy.db")
	raw, err := sql.Open("sqlite", path)
	if err != nil {
		t.Fatalf("open raw db: %v", err)
	}
	defer raw.Close()
	if _, err := raw.Exec(legacySchema); err != nil {
		t.Fatalf("create legacy schema: %v", err)
	}
	return path
}

func schemaVersion(t *testing.T, db *sql.DB) int {
	t.Helper()
	var v int
	if err := db.QueryRow("PRAGMA user_version;").Scan(&v); err != nil {
		t.Fatalf("read user_version: %v", err)
	}
	return v
}

func TestMigrations_FreshDatabaseReachesLatestVersion(t *testing.T) {
	manager, err := sqlite.NewDBManager(filepath.Join(t.TempDir(), "fresh.db"))
	if err != nil {
		t.Fatalf("NewDBManager: %v", err)
	}
	defer manager.Close()

	if got := schemaVersion(t, manager.SQLDB()); got != sqlite.SchemaVersion {
		t.Errorf("user_version = %d, want %d", got, sqlite.SchemaVersion)
	}
}

func TestMigrations_UpgradeLegacyDatabaseInPlace(t *testing.T) {
	path := createLegacyDB(t)

	manager, err := sqlite.NewDBManager(path)
	if err != nil {
		t.Fatalf("NewDBManager on legacy db: %v", err)
	}
	defer manager.Close()
	ctx := context.Background()

	if got := schemaVersion(t, manager.SQLDB()); got != sqlite.SchemaVersion {
		t.Errorf("user_version = %d, want %d", got, sqlite.SchemaVersion)
	}

	// trust_status was added to the existing mcp_servers table, keeping the row.
	server, err := sqlite.NewMCPServerRepository(manager.SQLDB()).GetServer(ctx, "legacy-fs")
	if err != nil {
		t.Fatalf("legacy MCP server lost: %v", err)
	}
	if server.TrustStatus != domain.TrustPendingAudit {
		t.Errorf("legacy server trust = %q, want %q", server.TrustStatus, domain.TrustPendingAudit)
	}

	// tool_approvals was rebuilt with the EXPIRED status, keeping the existing rows.
	approvals := sqlite.NewToolApprovalRepository(manager.SQLDB())
	legacy, err := approvals.GetApproval(ctx, "22222222-2222-2222-2222-222222222222")
	if err != nil {
		t.Fatalf("legacy approval lost: %v", err)
	}
	if legacy.Status != domain.ApprovalApproved {
		t.Errorf("legacy approval status = %q, want APPROVED", legacy.Status)
	}
	legacy.Status = domain.ApprovalExpired
	if err := approvals.SaveApproval(ctx, legacy); err != nil {
		t.Fatalf("EXPIRED rejected by the migrated tool_approvals table: %v", err)
	}

	// The cascade from chat_sessions survived the table rebuild.
	if _, err := manager.SQLDB().Exec("DELETE FROM chat_sessions WHERE id = '11111111-1111-1111-1111-111111111111';"); err != nil {
		t.Fatalf("delete session: %v", err)
	}
	if _, err := approvals.GetApproval(ctx, legacy.ID); err == nil {
		t.Error("approval survived deleting its session: ON DELETE CASCADE lost in the rebuild")
	}
}

func TestMigrations_SeedsRunOnlyOnce(t *testing.T) {
	path := filepath.Join(t.TempDir(), "jun.db")
	manager, err := sqlite.NewDBManager(path)
	if err != nil {
		t.Fatalf("NewDBManager: %v", err)
	}
	if _, err := manager.SQLDB().Exec("DELETE FROM llm_providers WHERE provider = 'OPENAI';"); err != nil {
		t.Fatalf("delete provider: %v", err)
	}
	if _, err := manager.SQLDB().Exec("DELETE FROM llm_models;"); err != nil {
		t.Fatalf("delete models: %v", err)
	}
	manager.Close()

	manager, err = sqlite.NewDBManager(path)
	if err != nil {
		t.Fatalf("reopen: %v", err)
	}
	defer manager.Close()

	var providers, models int
	_ = manager.SQLDB().QueryRow("SELECT COUNT(*) FROM llm_providers WHERE provider = 'OPENAI';").Scan(&providers)
	_ = manager.SQLDB().QueryRow("SELECT COUNT(*) FROM llm_models;").Scan(&models)
	if providers != 0 {
		t.Error("deleted OPENAI provider was re-seeded on boot")
	}
	if models != 0 {
		t.Error("deleted default model was re-seeded on boot")
	}
}

func TestMigrations_RefusesNewerSchema(t *testing.T) {
	path := filepath.Join(t.TempDir(), "jun.db")
	manager, err := sqlite.NewDBManager(path)
	if err != nil {
		t.Fatalf("NewDBManager: %v", err)
	}
	if _, err := manager.SQLDB().Exec("PRAGMA user_version = 999;"); err != nil {
		t.Fatalf("bump user_version: %v", err)
	}
	manager.Close()

	_, err = sqlite.NewDBManager(path)
	if err == nil || !strings.Contains(err.Error(), "newer") {
		t.Fatalf("expected a newer-schema error, got %v", err)
	}
}

func TestMigrations_FailedMigrationLeavesVersionUntouched(t *testing.T) {
	path := createLegacyDB(t)
	raw, err := sql.Open("sqlite", path)
	if err != nil {
		t.Fatalf("open raw db: %v", err)
	}
	// A name clash makes the tool_approvals rebuild fail midway.
	if _, err := raw.Exec("CREATE TABLE tool_approvals_new (x INTEGER);"); err != nil {
		t.Fatalf("create clash: %v", err)
	}
	raw.Close()

	if _, err := sqlite.NewDBManager(path); err == nil {
		t.Fatal("expected the migration to fail")
	}

	raw, err = sql.Open("sqlite", path)
	if err != nil {
		t.Fatalf("reopen raw db: %v", err)
	}
	defer raw.Close()
	if got := schemaVersion(t, raw); got != 1 {
		t.Errorf("user_version = %d after a failed migration 2, want 1 (migration 1 committed, 2 rolled back)", got)
	}
	var approvals int
	if err := raw.QueryRow("SELECT COUNT(*) FROM tool_approvals;").Scan(&approvals); err != nil || approvals != 1 {
		t.Errorf("tool_approvals not intact after rollback: count=%d err=%v", approvals, err)
	}
}
