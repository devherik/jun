// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"database/sql"
	"errors"
	"fmt"

	"github.com/devherik/jun/harness/core/domain"
)

// SessionRepository implements the usecase.SessionRepository interface using SQLite.
type SessionRepository struct {
	db *sql.DB
}

// NewSessionRepository creates a new SessionRepository.
func NewSessionRepository(db *sql.DB) *SessionRepository {
	return &SessionRepository{db: db}
}

// CreateSession persists a new ChatSession.
func (r *SessionRepository) CreateSession(ctx context.Context, session *domain.ChatSession) error {
	query := `
INSERT INTO chat_sessions (id, title, created_at, system_prompt_override)
VALUES (?, ?, ?, ?);
`
	_, err := r.db.ExecContext(ctx, query, session.ID, session.Title, session.CreatedAt, session.SystemPromptOverride)
	if err != nil {
		return fmt.Errorf("failed to create chat session: %w", err)
	}
	return nil
}

// GetSession retrieves a ChatSession by its ID, translating sql.ErrNoRows to domain.ErrSessionNotFound.
func (r *SessionRepository) GetSession(ctx context.Context, id string) (*domain.ChatSession, error) {
	query := `
SELECT id, title, created_at, system_prompt_override
FROM chat_sessions
WHERE id = ?;
`
	row := r.db.QueryRowContext(ctx, query, id)
	var session domain.ChatSession
	err := row.Scan(&session.ID, &session.Title, &session.CreatedAt, &session.SystemPromptOverride)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, domain.ErrSessionNotFound
		}
		return nil, fmt.Errorf("failed to get chat session: %w", err)
	}
	return &session, nil
}

// ListSessions retrieves all chat sessions sorted by creation time descending.
func (r *SessionRepository) ListSessions(ctx context.Context) ([]*domain.ChatSession, error) {
	query := `
SELECT id, title, created_at, system_prompt_override
FROM chat_sessions
ORDER BY created_at DESC;
`
	rows, err := r.db.QueryContext(ctx, query)
	if err != nil {
		return nil, fmt.Errorf("failed to list chat sessions: %w", err)
	}
	defer rows.Close()

	var sessions []*domain.ChatSession
	for rows.Next() {
		var session domain.ChatSession
		if err := rows.Scan(&session.ID, &session.Title, &session.CreatedAt, &session.SystemPromptOverride); err != nil {
			return nil, fmt.Errorf("failed to scan chat session: %w", err)
		}
		sessions = append(sessions, &session)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error during chat session rows scan: %w", err)
	}
	return sessions, nil
}

// DeleteSession removes a chat session, returning ErrSessionNotFound if no rows were deleted.
func (r *SessionRepository) DeleteSession(ctx context.Context, id string) error {
	query := `
DELETE FROM chat_sessions
WHERE id = ?;
`
	res, err := r.db.ExecContext(ctx, query, id)
	if err != nil {
		return fmt.Errorf("failed to delete chat session: %w", err)
	}
	rowsAffected, err := res.RowsAffected()
	if err != nil {
		return fmt.Errorf("failed to check rows affected: %w", err)
	}
	if rowsAffected == 0 {
		return domain.ErrSessionNotFound
	}
	return nil
}

// UpdateSessionTitle updates the title of an existing chat session.
func (r *SessionRepository) UpdateSessionTitle(ctx context.Context, id string, title string) error {
	query := `
UPDATE chat_sessions
SET title = ?
WHERE id = ?;
`
	res, err := r.db.ExecContext(ctx, query, title, id)
	if err != nil {
		return fmt.Errorf("failed to update chat session title: %w", err)
	}
	rowsAffected, err := res.RowsAffected()
	if err != nil {
		return fmt.Errorf("failed to check rows affected: %w", err)
	}
	if rowsAffected == 0 {
		return domain.ErrSessionNotFound
	}
	return nil
}

// SaveMessage commits an immutable Message to a session.
func (r *SessionRepository) SaveMessage(ctx context.Context, message *domain.Message) error {
	query := `
INSERT INTO messages (id, session_id, sender, content, created_at)
VALUES (?, ?, ?, ?, ?);
`
	_, err := r.db.ExecContext(ctx, query, message.ID, message.SessionID, string(message.Sender), message.Content, message.CreatedAt)
	if err != nil {
		return fmt.Errorf("failed to save message: %w", err)
	}
	return nil
}

// GetSessionMessages returns the message history of a session in chronological order.
func (r *SessionRepository) GetSessionMessages(ctx context.Context, sessionID string) ([]*domain.Message, error) {
	// Verify session exists first to throw domain ErrSessionNotFound if it doesn't
	if _, err := r.GetSession(ctx, sessionID); err != nil {
		return nil, err
	}

	query := `
SELECT id, session_id, sender, content, created_at
FROM messages
WHERE session_id = ?
ORDER BY created_at ASC;
`
	rows, err := r.db.QueryContext(ctx, query, sessionID)
	if err != nil {
		return nil, fmt.Errorf("failed to get messages: %w", err)
	}
	defer rows.Close()

	var messages []*domain.Message
	for rows.Next() {
		var msg domain.Message
		var senderStr string
		if err := rows.Scan(&msg.ID, &msg.SessionID, &senderStr, &msg.Content, &msg.CreatedAt); err != nil {
			return nil, fmt.Errorf("failed to scan message: %w", err)
		}
		msg.Sender = domain.MessageSender(senderStr)
		messages = append(messages, &msg)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error during messages rows scan: %w", err)
	}
	return messages, nil
}
