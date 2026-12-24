// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
)

// migration is one schema step. Migrations are append-only: once released, a step must never be
// edited, because databases that already ran it will not run it again.
type migration struct {
	name  string
	apply func(ctx context.Context, tx *sql.Tx) error
}

// migrations[i] upgrades the schema from version i to i+1, tracked in PRAGMA user_version.
var migrations = []migration{
	{name: "baseline schema and seeds", apply: migrateBaseline},
	{name: "tool_approvals EXPIRED status", apply: migrateToolApprovalsExpired},
	{name: "mcp_servers env and headers", apply: migrateMCPServerMetadata},
}

// SchemaVersion is the user_version of a fully migrated database.
var SchemaVersion = len(migrations)

// runMigrations applies every pending migration, each in its own transaction together with the
// version bump, so a failing step leaves the database at the last version that fully applied.
func runMigrations(ctx context.Context, db *sql.DB) error {
	for {
		done, err := applyNextMigration(ctx, db)
		if err != nil || done {
			return err
		}
	}
}

func applyNextMigration(ctx context.Context, db *sql.DB) (done bool, err error) {
	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		return false, fmt.Errorf("begin migration: %w", err)
	}
	defer func() {
		if err != nil {
			_ = tx.Rollback()
		}
	}()

	// Read the version inside the transaction so a concurrent daemon cannot apply the same step.
	var version int
	if err := tx.QueryRowContext(ctx, "PRAGMA user_version;").Scan(&version); err != nil {
		return false, fmt.Errorf("read schema version: %w", err)
	}
	switch {
	case version > len(migrations):
		return false, fmt.Errorf("database schema version %d is newer than this daemon supports (%d)", version, len(migrations))
	case version == len(migrations):
		return true, tx.Rollback()
	}

	step := migrations[version]
	if err := step.apply(ctx, tx); err != nil {
		return false, fmt.Errorf("migration %d (%s): %w", version+1, step.name, err)
	}
	// PRAGMA does not take bound parameters; version is an int we control.
	if _, err := tx.ExecContext(ctx, fmt.Sprintf("PRAGMA user_version = %d;", version+1)); err != nil {
		return false, fmt.Errorf("migration %d (%s): set schema version: %w", version+1, step.name, err)
	}
	if err := tx.Commit(); err != nil {
		return false, fmt.Errorf("migration %d (%s): commit: %w", version+1, step.name, err)
	}
	return false, nil
}

func execAll(ctx context.Context, tx *sql.Tx, statements ...string) error {
	for _, stmt := range statements {
		if _, err := tx.ExecContext(ctx, stmt); err != nil {
			return err
		}
	}
	return nil
}

func columnExists(ctx context.Context, tx *sql.Tx, table, column string) (bool, error) {
	var n int
	err := tx.QueryRowContext(ctx, "SELECT COUNT(*) FROM pragma_table_info(?) WHERE name = ?;", table, column).Scan(&n)
	return n > 0, err
}

// migrateBaseline creates the schema as it stood before versioning existed and runs, once, the
// seeds and repairs that used to run on every boot. Databases created before versioning arrive
// here with user_version 0 and most tables present, so every statement must be idempotent.
func migrateBaseline(ctx context.Context, tx *sql.Tx) error {
	if _, err := tx.ExecContext(ctx, baselineSchema); err != nil {
		return fmt.Errorf("create schema: %w", err)
	}

	hasTrust, err := columnExists(ctx, tx, "mcp_servers", "trust_status")
	if err != nil {
		return fmt.Errorf("inspect mcp_servers: %w", err)
	}
	if !hasTrust {
		if _, err := tx.ExecContext(ctx, "ALTER TABLE mcp_servers ADD COLUMN trust_status TEXT NOT NULL CHECK(trust_status IN ('PENDING_AUDIT', 'TRUSTED', 'BLOCKED')) DEFAULT 'PENDING_AUDIT';"); err != nil {
			return fmt.Errorf("add mcp_servers.trust_status: %w", err)
		}
	}

	if _, err := tx.ExecContext(ctx, "INSERT OR IGNORE INTO security_settings (id, sandbox_mode, sandbox_path, allow_file_tools, allow_terminal_tool, require_terminal_hitl) VALUES (1, 'SANDBOXED', '.', 1, 1, 1);"); err != nil {
		return fmt.Errorf("seed security settings: %w", err)
	}
	if err := seedStandardProviders(ctx, tx); err != nil {
		return err
	}
	if err := execAll(ctx, tx, legacyOrphanModelRepairs...); err != nil {
		return fmt.Errorf("repair orphaned models: %w", err)
	}
	return seedDefaultGeminiModel(ctx, tx)
}

func seedStandardProviders(ctx context.Context, tx *sql.Tx) error {
	var hasActive int
	if err := tx.QueryRowContext(ctx, "SELECT COUNT(*) FROM llm_providers WHERE is_active = 1;").Scan(&hasActive); err != nil {
		return fmt.Errorf("count active providers: %w", err)
	}
	for _, p := range []string{"GEMINI", "OPENAI", "ANTHROPIC", "OLLAMA", "CUSTOM"} {
		var exists int
		if err := tx.QueryRowContext(ctx, "SELECT COUNT(*) FROM llm_providers WHERE provider = ?;", p).Scan(&exists); err != nil {
			return fmt.Errorf("look up provider %s: %w", p, err)
		}
		if exists > 0 {
			continue
		}
		active := 0
		if hasActive == 0 && p == "GEMINI" {
			active, hasActive = 1, 1
		}
		if _, err := tx.ExecContext(ctx, "INSERT INTO llm_providers (id, provider, api_key, base_url, is_active) VALUES (?, ?, '', '', ?);", generateUUID(), p, active); err != nil {
			return fmt.Errorf("seed provider %s: %w", p, err)
		}
	}
	return nil
}

func seedDefaultGeminiModel(ctx context.Context, tx *sql.Tx) error {
	var geminiID string
	err := tx.QueryRowContext(ctx, "SELECT id FROM llm_providers WHERE provider = 'GEMINI' LIMIT 1;").Scan(&geminiID)
	if errors.Is(err, sql.ErrNoRows) {
		return nil
	}
	if err != nil {
		return fmt.Errorf("look up Gemini provider: %w", err)
	}

	var hasDefault, active int
	if err := tx.QueryRowContext(ctx, `
SELECT COALESCE(SUM(model_name = 'gemini-2.0-flash'), 0), COALESCE(SUM(is_active), 0)
FROM llm_models WHERE provider_id = ?;`, geminiID).Scan(&hasDefault, &active); err != nil {
		return fmt.Errorf("inspect Gemini models: %w", err)
	}
	if hasDefault > 0 {
		return nil
	}
	isActive := 0
	if active == 0 {
		isActive = 1
	}
	if _, err := tx.ExecContext(ctx, "INSERT INTO llm_models (id, provider_id, model_name, display_name, is_active) VALUES (?, ?, 'gemini-2.0-flash', 'Gemini 2.0 Flash', ?);", generateUUID(), geminiID, isActive); err != nil {
		return fmt.Errorf("seed default Gemini model: %w", err)
	}
	return nil
}

// migrateToolApprovalsExpired adds EXPIRED to the tool_approvals status CHECK. SQLite cannot alter
// a CHECK constraint, so the table is rebuilt; nothing references tool_approvals, so it can be
// dropped with foreign keys on. Rows whose session no longer exists are dropped (the cascade
// would have removed them had foreign keys been enforced on every connection).
func migrateToolApprovalsExpired(ctx context.Context, tx *sql.Tx) error {
	return execAll(ctx, tx,
		`CREATE TABLE tool_approvals_new (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    session_id TEXT NOT NULL,
    mcp_server_name TEXT NOT NULL,
    tool_name TEXT NOT NULL,
    arguments TEXT NOT NULL,
    status TEXT NOT NULL CHECK(status IN ('PENDING', 'APPROVED', 'REJECTED', 'EXPIRED')) DEFAULT 'PENDING',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(session_id) REFERENCES chat_sessions(id) ON DELETE CASCADE
);`,
		`INSERT INTO tool_approvals_new (id, session_id, mcp_server_name, tool_name, arguments, status, created_at)
SELECT id, session_id, mcp_server_name, tool_name, arguments, status, created_at
FROM tool_approvals
WHERE session_id IN (SELECT id FROM chat_sessions);`,
		`DROP TABLE tool_approvals;`,
		`ALTER TABLE tool_approvals_new RENAME TO tool_approvals;`,
	)
}

func migrateMCPServerMetadata(ctx context.Context, tx *sql.Tx) error {
	hasEnv, err := columnExists(ctx, tx, "mcp_servers", "env")
	if err != nil {
		return err
	}
	if !hasEnv {
		if _, err := tx.ExecContext(ctx, "ALTER TABLE mcp_servers ADD COLUMN env TEXT NOT NULL DEFAULT '{}';"); err != nil {
			return err
		}
	}
	hasHeaders, err := columnExists(ctx, tx, "mcp_servers", "headers")
	if err != nil {
		return err
	}
	if !hasHeaders {
		if _, err := tx.ExecContext(ctx, "ALTER TABLE mcp_servers ADD COLUMN headers TEXT NOT NULL DEFAULT '{}';"); err != nil {
			return err
		}
	}
	return nil
}

// legacyOrphanModelRepairs re-points models left behind by early builds, which used fixed
// provider IDs such as 'provider-gemini', to the seeded provider of the same family.
var legacyOrphanModelRepairs = []string{
	`UPDATE llm_models
	 SET provider_id = (SELECT id FROM llm_providers WHERE provider = 'GEMINI' LIMIT 1)
	 WHERE (lower(model_name) LIKE 'gemini%' OR lower(provider_id) = 'provider-gemini')
	   AND provider_id NOT IN (SELECT id FROM llm_providers);`,

	`UPDATE llm_models
	 SET provider_id = (SELECT id FROM llm_providers WHERE provider = 'OLLAMA' LIMIT 1)
	 WHERE (lower(model_name) LIKE 'llama%' OR lower(model_name) LIKE 'mistral%' OR lower(model_name) LIKE 'qwen%' OR lower(model_name) LIKE 'deepseek%' OR lower(provider_id) = 'provider-ollama')
	   AND provider_id NOT IN (SELECT id FROM llm_providers);`,

	`UPDATE llm_models
	 SET provider_id = (SELECT id FROM llm_providers WHERE provider = 'OPENAI' LIMIT 1)
	 WHERE (lower(model_name) LIKE 'gpt%' OR lower(provider_id) = 'provider-openai')
	   AND provider_id NOT IN (SELECT id FROM llm_providers);`,

	`UPDATE llm_models
	 SET provider_id = (SELECT id FROM llm_providers WHERE provider = 'ANTHROPIC' LIMIT 1)
	 WHERE (lower(model_name) LIKE 'claude%' OR lower(provider_id) = 'provider-anthropic')
	   AND provider_id NOT IN (SELECT id FROM llm_providers);`,
}

// baselineSchema is the schema as of the first versioned release. Do not edit: later changes go
// in new migrations.
const baselineSchema = `
-- Chat Sessions
CREATE TABLE IF NOT EXISTS chat_sessions (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    title TEXT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    system_prompt_override TEXT NOT NULL DEFAULT ''
);

CREATE INDEX IF NOT EXISTS idx_chat_sessions_created_at ON chat_sessions(created_at DESC);

-- Messages
CREATE TABLE IF NOT EXISTS messages (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    session_id TEXT NOT NULL,
    sender TEXT NOT NULL CHECK(sender IN ('USER', 'AGENT', 'SYSTEM', 'TOOL')),
    content TEXT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(session_id) REFERENCES chat_sessions(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_messages_session_chrono ON messages(session_id, created_at ASC);

-- MCP Server Configurations
CREATE TABLE IF NOT EXISTS mcp_servers (
    name TEXT PRIMARY KEY NOT NULL,
    transport TEXT NOT NULL CHECK(transport IN ('STDIO', 'SSE')),
    execution_path TEXT NOT NULL DEFAULT '',
    args TEXT NOT NULL DEFAULT '[]', -- JSON array of strings
    is_active INTEGER NOT NULL CHECK(is_active IN (0, 1)) DEFAULT 0,
    trust_status TEXT NOT NULL CHECK(trust_status IN ('PENDING_AUDIT', 'TRUSTED', 'BLOCKED')) DEFAULT 'PENDING_AUDIT'
);

-- LLM Provider Configurations (BYOK)
CREATE TABLE IF NOT EXISTS llm_providers (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    provider TEXT NOT NULL CHECK(provider IN ('GEMINI', 'OPENAI', 'ANTHROPIC', 'OLLAMA', 'CUSTOM')),
    api_key TEXT NOT NULL DEFAULT '',
    base_url TEXT NOT NULL DEFAULT '',
    is_active INTEGER NOT NULL CHECK(is_active IN (0, 1)) DEFAULT 0
);

-- LLM Models
CREATE TABLE IF NOT EXISTS llm_models (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    provider_id TEXT NOT NULL,
    model_name TEXT NOT NULL,
    display_name TEXT NOT NULL,
    is_active INTEGER NOT NULL CHECK(is_active IN (0, 1)) DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(provider_id) REFERENCES llm_providers(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_llm_models_provider ON llm_models(provider_id);
CREATE INDEX IF NOT EXISTS idx_llm_models_active ON llm_models(is_active);

-- LLM Invocation Telemetry
CREATE TABLE IF NOT EXISTS llm_telemetry (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    session_id TEXT,
    model TEXT NOT NULL,
    prompt_tokens INTEGER NOT NULL,
    completion_tokens INTEGER NOT NULL,
    total_tokens INTEGER NOT NULL,
    duration_ms INTEGER NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(session_id) REFERENCES chat_sessions(id) ON DELETE SET NULL
);

-- Tool Call Telemetry
CREATE TABLE IF NOT EXISTS tool_telemetry (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    session_id TEXT,
    llm_call_id TEXT,
    tool_name TEXT NOT NULL,
    arguments TEXT NOT NULL,
    status TEXT NOT NULL CHECK(status IN ('SUCCESS', 'FAILURE', 'TIMEOUT')),
    duration_ms INTEGER NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(session_id) REFERENCES chat_sessions(id) ON DELETE SET NULL,
    FOREIGN KEY(llm_call_id) REFERENCES llm_telemetry(id) ON DELETE SET NULL
);

-- Tool Approvals (Human-in-the-loop)
CREATE TABLE IF NOT EXISTS tool_approvals (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    session_id TEXT NOT NULL,
    mcp_server_name TEXT NOT NULL,
    tool_name TEXT NOT NULL,
    arguments TEXT NOT NULL,
    status TEXT NOT NULL CHECK(status IN ('PENDING', 'APPROVED', 'REJECTED')) DEFAULT 'PENDING',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(session_id) REFERENCES chat_sessions(id) ON DELETE CASCADE
);

-- RAG Document chunks
CREATE TABLE IF NOT EXISTS document_chunks (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    document_name TEXT NOT NULL,
    chunk_index INTEGER NOT NULL,
    content TEXT NOT NULL,
    metadata TEXT NOT NULL DEFAULT '{}',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- FTS5 Virtual Table for full-text search indexing
CREATE VIRTUAL TABLE IF NOT EXISTS document_chunks_fts USING fts5(
    content,
    content='document_chunks',
    content_rowid='id'
);

-- Triggers to automatically update the FTS5 virtual table
CREATE TRIGGER IF NOT EXISTS trg_document_chunks_ai AFTER INSERT ON document_chunks BEGIN
    INSERT INTO document_chunks_fts(rowid, content) VALUES (new.id, new.content);
END;

CREATE TRIGGER IF NOT EXISTS trg_document_chunks_ad AFTER DELETE ON document_chunks BEGIN
    INSERT INTO document_chunks_fts(document_chunks_fts, rowid, content) VALUES('delete', old.id, old.content);
END;

CREATE TRIGGER IF NOT EXISTS trg_document_chunks_au AFTER UPDATE ON document_chunks BEGIN
    INSERT INTO document_chunks_fts(document_chunks_fts, rowid, content) VALUES('delete', old.id, old.content);
    INSERT INTO document_chunks_fts(rowid, content) VALUES (new.id, new.content);
END;

-- System Security Settings (Singleton record id=1)
CREATE TABLE IF NOT EXISTS security_settings (
    id INTEGER PRIMARY KEY CHECK(id = 1),
    sandbox_mode TEXT NOT NULL CHECK(sandbox_mode IN ('SANDBOXED', 'FREE')) DEFAULT 'SANDBOXED',
    sandbox_path TEXT NOT NULL DEFAULT '.',
    allow_file_tools INTEGER NOT NULL CHECK(allow_file_tools IN (0, 1)) DEFAULT 1,
    allow_terminal_tool INTEGER NOT NULL CHECK(allow_terminal_tool IN (0, 1)) DEFAULT 1,
    require_terminal_hitl INTEGER NOT NULL CHECK(require_terminal_hitl IN (0, 1)) DEFAULT 1
);

-- Safe Commands Allowlist
CREATE TABLE IF NOT EXISTS safe_commands (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id) == 36),
    pattern TEXT NOT NULL UNIQUE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_safe_commands_pattern ON safe_commands(pattern);
`
