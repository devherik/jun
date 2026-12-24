// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"crypto/rand"
	"database/sql"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/devherik/jun/harness/core/domain"
)

type SecurityRepository struct {
	db *sql.DB
}

func NewSecurityRepository(db *sql.DB) *SecurityRepository {
	return &SecurityRepository{db: db}
}

func (r *SecurityRepository) GetSecuritySettings(ctx context.Context) (*domain.SecuritySettings, error) {
	query := `
SELECT sandbox_mode, sandbox_path, allow_file_tools, allow_terminal_tool, require_terminal_hitl
FROM security_settings
WHERE id = 1;
`
	row := r.db.QueryRowContext(ctx, query)
	var modeStr string
	var path string
	var allowFileInt, allowTermInt, reqHitlInt int

	err := row.Scan(&modeStr, &path, &allowFileInt, &allowTermInt, &reqHitlInt)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return domain.DefaultSecuritySettings(), nil
		}
		return nil, fmt.Errorf("failed to query security settings: %w", err)
	}

	return &domain.SecuritySettings{
		SandboxMode:         domain.SandboxMode(modeStr),
		SandboxPath:         path,
		AllowFileTools:      allowFileInt == 1,
		AllowTerminalTool:   allowTermInt == 1,
		RequireTerminalHITL: reqHitlInt == 1,
	}, nil
}

func (r *SecurityRepository) SaveSecuritySettings(ctx context.Context, settings *domain.SecuritySettings) error {
	if settings == nil {
		return errors.New("settings cannot be nil")
	}

	mode := string(settings.SandboxMode)
	if mode == "" {
		mode = string(domain.SandboxModeSandboxed)
	}

	query := `
INSERT INTO security_settings (id, sandbox_mode, sandbox_path, allow_file_tools, allow_terminal_tool, require_terminal_hitl)
VALUES (1, ?, ?, ?, ?, ?)
ON CONFLICT(id) DO UPDATE SET
	sandbox_mode = excluded.sandbox_mode,
	sandbox_path = excluded.sandbox_path,
	allow_file_tools = excluded.allow_file_tools,
	allow_terminal_tool = excluded.allow_terminal_tool,
	require_terminal_hitl = excluded.require_terminal_hitl;
`
	allowFile := 0
	if settings.AllowFileTools {
		allowFile = 1
	}
	allowTerm := 0
	if settings.AllowTerminalTool {
		allowTerm = 1
	}
	reqHitl := 0
	if settings.RequireTerminalHITL {
		reqHitl = 1
	}

	_, err := r.db.ExecContext(ctx, query, mode, settings.SandboxPath, allowFile, allowTerm, reqHitl)
	if err != nil {
		return fmt.Errorf("failed to save security settings: %w", err)
	}
	return nil
}

func (r *SecurityRepository) ListSafeCommands(ctx context.Context) ([]*domain.SafeCommand, error) {
	query := `SELECT id, pattern, created_at FROM safe_commands ORDER BY created_at DESC;`
	rows, err := r.db.QueryContext(ctx, query)
	if err != nil {
		return nil, fmt.Errorf("failed to query safe commands: %w", err)
	}
	defer rows.Close()

	var commands []*domain.SafeCommand
	for rows.Next() {
		var cmd domain.SafeCommand
		var createdStr string
		if err := rows.Scan(&cmd.ID, &cmd.Pattern, &createdStr); err != nil {
			return nil, fmt.Errorf("failed to scan safe command: %w", err)
		}
		cmd.CreatedAt = parseTime(createdStr)
		commands = append(commands, &cmd)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("rows iteration error: %w", err)
	}

	return commands, nil
}

func (r *SecurityRepository) AddSafeCommand(ctx context.Context, pattern string) (*domain.SafeCommand, error) {
	trimmed := strings.TrimSpace(pattern)
	if trimmed == "" {
		return nil, errors.New("safe command pattern cannot be empty")
	}

	// Check if already exists
	queryCheck := `SELECT id, pattern, created_at FROM safe_commands WHERE pattern = ?;`
	row := r.db.QueryRowContext(ctx, queryCheck, trimmed)
	var existing domain.SafeCommand
	var createdStr string
	if err := row.Scan(&existing.ID, &existing.Pattern, &createdStr); err == nil {
		existing.CreatedAt = parseTime(createdStr)
		return &existing, nil
	}

	id := generateRandomUUID()
	now := time.Now()
	query := `INSERT INTO safe_commands (id, pattern, created_at) VALUES (?, ?, ?);`
	_, err := r.db.ExecContext(ctx, query, id, trimmed, now)
	if err != nil {
		return nil, fmt.Errorf("failed to insert safe command: %w", err)
	}

	return &domain.SafeCommand{
		ID:        id,
		Pattern:   trimmed,
		CreatedAt: now,
	}, nil
}

func (r *SecurityRepository) DeleteSafeCommand(ctx context.Context, id string) error {
	query := `DELETE FROM safe_commands WHERE id = ?;`
	_, err := r.db.ExecContext(ctx, query, id)
	if err != nil {
		return fmt.Errorf("failed to delete safe command: %w", err)
	}
	return nil
}

func parseTime(tStr string) time.Time {
	t, err := time.Parse(time.RFC3339, tStr)
	if err == nil {
		return t
	}
	t, err = time.Parse("2006-01-02 15:04:05", tStr)
	if err == nil {
		return t
	}
	return time.Now()
}

func generateRandomUUID() string {
	b := make([]byte, 16)
	_, _ = rand.Read(b)
	return fmt.Sprintf("%08x-%04x-%04x-%04x-%012x",
		b[0:4], b[4:6], b[6:8], b[8:10], b[10:])
}
