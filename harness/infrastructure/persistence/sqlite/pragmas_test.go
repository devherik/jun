// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite_test

import (
	"path/filepath"
	"testing"

	"github.com/devherik/jun/harness/infrastructure/persistence/sqlite"
)

// The pool may replace its connection at any time (idle timeout, driver.ErrBadConn); a fresh
// connection must still enforce foreign keys and wait on locks.
func TestDBManager_PragmasApplyToEveryConnection(t *testing.T) {
	manager, err := sqlite.NewDBManager(filepath.Join(t.TempDir(), "jun.db"))
	if err != nil {
		t.Fatalf("NewDBManager: %v", err)
	}
	defer manager.Close()
	db := manager.SQLDB()

	// Without idle connections every statement runs on a newly opened connection.
	db.SetMaxIdleConns(0)

	var foreignKeys, busyTimeout int
	var journalMode string
	if err := db.QueryRow("PRAGMA foreign_keys;").Scan(&foreignKeys); err != nil {
		t.Fatalf("read foreign_keys: %v", err)
	}
	if err := db.QueryRow("PRAGMA busy_timeout;").Scan(&busyTimeout); err != nil {
		t.Fatalf("read busy_timeout: %v", err)
	}
	if err := db.QueryRow("PRAGMA journal_mode;").Scan(&journalMode); err != nil {
		t.Fatalf("read journal_mode: %v", err)
	}
	if foreignKeys != 1 {
		t.Errorf("foreign_keys = %d on a new connection, want 1", foreignKeys)
	}
	if busyTimeout != 5000 {
		t.Errorf("busy_timeout = %d on a new connection, want 5000", busyTimeout)
	}
	if journalMode != "wal" {
		t.Errorf("journal_mode = %q, want wal", journalMode)
	}
}

func TestDBManager_AcceptsDSNWithQuery(t *testing.T) {
	manager, err := sqlite.NewDBManager(filepath.Join(t.TempDir(), "jun.db") + "?_txlock=immediate")
	if err != nil {
		t.Fatalf("NewDBManager with an existing query string: %v", err)
	}
	defer manager.Close()
	var foreignKeys int
	_ = manager.SQLDB().QueryRow("PRAGMA foreign_keys;").Scan(&foreignKeys)
	if foreignKeys != 1 {
		t.Errorf("foreign_keys = %d, want 1", foreignKeys)
	}
}
