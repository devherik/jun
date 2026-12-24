// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"crypto/rand"
	"database/sql"
	"fmt"
	"net/url"
	"strings"

	_ "modernc.org/sqlite"
)

// DBManager handles connection pooling, migrations, and SQLite pragma configuration.
type DBManager struct {
	db *sql.DB
}

// NewDBManager opens the SQLite connection pool, applies WAL mode and busy timeout, and runs any
// pending migrations (see migrations.go).
func NewDBManager(dsn string) (*DBManager, error) {
	db, err := sql.Open("sqlite", withConnectionPragmas(dsn))
	if err != nil {
		return nil, fmt.Errorf("failed to open sqlite database: %w", err)
	}

	// SQLite connection pooling: we enforce 1 connection to avoid database lock errors
	db.SetMaxOpenConns(1)

	if err := db.Ping(); err != nil {
		db.Close()
		return nil, fmt.Errorf("failed to ping sqlite database: %w", err)
	}

	manager := &DBManager{db: db}
	if err := manager.migrate(); err != nil {
		db.Close()
		return nil, fmt.Errorf("failed to run database migrations: %w", err)
	}

	return manager, nil
}

// connectionPragmas are applied by the driver to every connection it opens. Running them once
// with Exec would configure only the first connection, and the pool may replace it at any time.
var connectionPragmas = []string{
	"foreign_keys(1)",
	"journal_mode(WAL)",
	"busy_timeout(5000)",
}

func withConnectionPragmas(dsn string) string {
	sep := "?"
	if strings.Contains(dsn, "?") {
		sep = "&"
	}
	for _, p := range connectionPragmas {
		dsn += sep + "_pragma=" + url.QueryEscape(p)
		sep = "&"
	}
	return dsn
}

// Close closes the database connection pool.
func (m *DBManager) Close() error {
	return m.db.Close()
}

// SQLDB returns the underlying raw sql.DB connection.
func (m *DBManager) SQLDB() *sql.DB {
	return m.db
}

func (m *DBManager) migrate() error {
	return runMigrations(context.Background(), m.db)
}

// Migrate applies any pending schema migrations; it is a no-op on an up-to-date database.
func (m *DBManager) Migrate() error {
	return m.migrate()
}

func generateUUID() string {
	b := make([]byte, 16)
	_, _ = rand.Read(b)
	return fmt.Sprintf("%08x-%04x-%04x-%04x-%012x",
		b[0:4], b[4:6], b[6:8], b[8:10], b[10:])
}
