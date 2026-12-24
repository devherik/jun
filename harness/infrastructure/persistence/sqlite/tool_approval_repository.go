// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"time"

	"github.com/devherik/jun/harness/core/domain"
)

type ToolApprovalRepository struct {
	db *sql.DB
}

func NewToolApprovalRepository(db *sql.DB) *ToolApprovalRepository {
	return &ToolApprovalRepository{db: db}
}

func (r *ToolApprovalRepository) SaveApproval(ctx context.Context, approval *domain.ToolApproval) error {
	query := `
INSERT INTO tool_approvals (id, session_id, mcp_server_name, tool_name, arguments, status, created_at)
VALUES (?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(id) DO UPDATE SET
	status = excluded.status;
`
	_, err := r.db.ExecContext(ctx, query,
		approval.ID,
		approval.SessionID,
		approval.MCPServerName,
		approval.ToolName,
		approval.Arguments,
		string(approval.Status),
		approval.CreatedAt,
	)
	if err != nil {
		return fmt.Errorf("failed to save tool approval: %w", err)
	}
	return nil
}

func (r *ToolApprovalRepository) GetApproval(ctx context.Context, id string) (*domain.ToolApproval, error) {
	query := `
SELECT id, session_id, mcp_server_name, tool_name, arguments, status, created_at
FROM tool_approvals
WHERE id = ?;
`
	row := r.db.QueryRowContext(ctx, query, id)
	var approval domain.ToolApproval
	var statusStr string
	var createdAtStr string

	err := row.Scan(
		&approval.ID,
		&approval.SessionID,
		&approval.MCPServerName,
		&approval.ToolName,
		&approval.Arguments,
		&statusStr,
		&createdAtStr,
	)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, errors.New("tool approval not found")
		}
		return nil, fmt.Errorf("failed to get tool approval: %w", err)
	}

	approval.Status = domain.ToolApprovalStatus(statusStr)
	createdAt, err := time.Parse(time.RFC3339, createdAtStr)
	if err != nil {
		// Try parsing default SQLite datetime format if RFC3339 fails
		createdAt, err = time.Parse("2006-01-02 15:04:05", createdAtStr)
		if err != nil {
			createdAt = time.Now() // Fallback
		}
	}
	approval.CreatedAt = createdAt

	return &approval, nil
}
