// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase_test

import (
	"context"
	"errors"
	"sync"

	"github.com/devherik/jun-harness/core/domain"
)

type MockSessionRepository struct {
	mu           sync.RWMutex
	sessions     map[string]*domain.ChatSession
	messages     map[string][]*domain.Message
	errToReturn  error
	deletedCalls []string
}

func NewMockSessionRepository() *MockSessionRepository {
	return &MockSessionRepository{
		sessions: make(map[string]*domain.ChatSession),
		messages: make(map[string][]*domain.Message),
	}
}

func (m *MockSessionRepository) CreateSession(ctx context.Context, session *domain.ChatSession) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.errToReturn != nil {
		return m.errToReturn
	}
	m.sessions[session.ID] = session
	return nil
}

func (m *MockSessionRepository) GetSession(ctx context.Context, id string) (*domain.ChatSession, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()
	if m.errToReturn != nil {
		return nil, m.errToReturn
	}
	s, ok := m.sessions[id]
	if !ok {
		return nil, domain.ErrSessionNotFound
	}
	return s, nil
}

func (m *MockSessionRepository) ListSessions(ctx context.Context) ([]*domain.ChatSession, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()
	if m.errToReturn != nil {
		return nil, m.errToReturn
	}
	var list []*domain.ChatSession
	for _, s := range m.sessions {
		list = append(list, s)
	}
	return list, nil
}

func (m *MockSessionRepository) DeleteSession(ctx context.Context, id string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.errToReturn != nil {
		return m.errToReturn
	}
	delete(m.sessions, id)
	delete(m.messages, id)
	m.deletedCalls = append(m.deletedCalls, id)
	return nil
}

func (m *MockSessionRepository) UpdateSessionTitle(ctx context.Context, id string, title string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.errToReturn != nil {
		return m.errToReturn
	}
	sess, ok := m.sessions[id]
	if !ok {
		return domain.ErrSessionNotFound
	}
	sess.Title = title
	return nil
}

func (m *MockSessionRepository) SaveMessage(ctx context.Context, message *domain.Message) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.errToReturn != nil {
		return m.errToReturn
	}
	// Mirror the SQLite PRIMARY KEY on messages.id: messages are immutable and saved once.
	for _, msgs := range m.messages {
		for _, existing := range msgs {
			if existing.ID == message.ID {
				return errors.New("UNIQUE constraint failed: messages.id")
			}
		}
	}
	m.messages[message.SessionID] = append(m.messages[message.SessionID], message)
	return nil
}

func (m *MockSessionRepository) GetSessionMessages(ctx context.Context, sessionID string) ([]*domain.Message, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()
	if m.errToReturn != nil {
		return nil, m.errToReturn
	}
	return m.messages[sessionID], nil
}

func (m *MockSessionRepository) SetError(err error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.errToReturn = err
}
