// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package sqlite

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

// MCPServerRepository implements the usecase.MCPServerRepository interface using SQLite.
type MCPServerRepository struct {
	db        *sql.DB
	encryptor usecase.SecretEncryptor
}

// NewMCPServerRepository creates a new MCPServerRepository.
func NewMCPServerRepository(db *sql.DB) *MCPServerRepository {
	return &MCPServerRepository{db: db}
}

// WithEncryptor attaches a SecretEncryptor so MCP server env and header values are encrypted at rest.
func (r *MCPServerRepository) WithEncryptor(encryptor usecase.SecretEncryptor) *MCPServerRepository {
	r.encryptor = encryptor
	return r
}

// SaveServer inserts or updates an MCP server configuration.
func (r *MCPServerRepository) SaveServer(ctx context.Context, server *domain.MCPServer) error {
	argsJSON, err := json.Marshal(server.Args)
	if err != nil {
		return fmt.Errorf("failed to marshal MCP arguments: %w", err)
	}
	envJSON, err := r.marshalEncryptedMap(server.Name, "env", server.Env)
	if err != nil {
		return fmt.Errorf("failed to marshal MCP env: %w", err)
	}
	headersJSON, err := r.marshalEncryptedMap(server.Name, "headers", server.Headers)
	if err != nil {
		return fmt.Errorf("failed to marshal MCP headers: %w", err)
	}

	query := `
INSERT INTO mcp_servers (name, transport, execution_path, args, env, headers, is_active, trust_status)
VALUES (?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(name) DO UPDATE SET
	transport = excluded.transport,
	execution_path = excluded.execution_path,
	args = excluded.args,
	env = excluded.env,
	headers = excluded.headers,
	is_active = excluded.is_active,
	trust_status = excluded.trust_status;
`
	activeVal := 0
	if server.IsActive {
		activeVal = 1
	}

	trustStatus := server.TrustStatus
	if trustStatus == "" {
		trustStatus = domain.TrustPendingAudit
	}

	_, err = r.db.ExecContext(ctx, query, server.Name, string(server.Transport), server.ExecutionPath, string(argsJSON), envJSON, headersJSON, activeVal, string(trustStatus))
	if err != nil {
		return fmt.Errorf("failed to save MCP server: %w", err)
	}
	return nil
}

// GetServer retrieves an MCP server by name.
func (r *MCPServerRepository) GetServer(ctx context.Context, name string) (*domain.MCPServer, error) {
	query := `
SELECT name, transport, execution_path, args, env, headers, is_active, trust_status
FROM mcp_servers
WHERE name = ?;
`
	row := r.db.QueryRowContext(ctx, query, name)
	var server domain.MCPServer
	var transportStr string
	var argsStr, envStr, headersStr string
	var activeVal int
	var trustStatusStr string

	err := row.Scan(&server.Name, &transportStr, &server.ExecutionPath, &argsStr, &envStr, &headersStr, &activeVal, &trustStatusStr)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, domain.ErrMcpServerNotFound
		}
		return nil, fmt.Errorf("failed to get MCP server: %w", err)
	}

	server.Transport = domain.MCPTransport(transportStr)
	server.IsActive = (activeVal == 1)
	server.TrustStatus = domain.MCPTrustStatus(trustStatusStr)

	if err := json.Unmarshal([]byte(argsStr), &server.Args); err != nil {
		return nil, fmt.Errorf("failed to unmarshal MCP arguments: %w", err)
	}
	if server.Env, err = r.unmarshalDecryptedMap(server.Name, "env", envStr); err != nil {
		return nil, fmt.Errorf("failed to unmarshal MCP env: %w", err)
	}
	if server.Headers, err = r.unmarshalDecryptedMap(server.Name, "headers", headersStr); err != nil {
		return nil, fmt.Errorf("failed to unmarshal MCP headers: %w", err)
	}

	return &server, nil
}

// ListServers retrieves all MCP server configurations.
func (r *MCPServerRepository) ListServers(ctx context.Context) ([]*domain.MCPServer, error) {
	query := `
SELECT name, transport, execution_path, args, env, headers, is_active, trust_status
FROM mcp_servers;
`
	rows, err := r.db.QueryContext(ctx, query)
	if err != nil {
		return nil, fmt.Errorf("failed to list MCP servers: %w", err)
	}
	defer rows.Close()

	var servers []*domain.MCPServer
	for rows.Next() {
		var server domain.MCPServer
		var transportStr string
		var argsStr, envStr, headersStr string
		var activeVal int
		var trustStatusStr string
		if err := rows.Scan(&server.Name, &transportStr, &server.ExecutionPath, &argsStr, &envStr, &headersStr, &activeVal, &trustStatusStr); err != nil {
			return nil, fmt.Errorf("failed to scan MCP server: %w", err)
		}
		server.Transport = domain.MCPTransport(transportStr)
		server.IsActive = (activeVal == 1)
		server.TrustStatus = domain.MCPTrustStatus(trustStatusStr)
		if err := json.Unmarshal([]byte(argsStr), &server.Args); err != nil {
			return nil, fmt.Errorf("failed to unmarshal MCP arguments: %w", err)
		}
		if server.Env, err = r.unmarshalDecryptedMap(server.Name, "env", envStr); err != nil {
			return nil, fmt.Errorf("failed to unmarshal MCP env: %w", err)
		}
		if server.Headers, err = r.unmarshalDecryptedMap(server.Name, "headers", headersStr); err != nil {
			return nil, fmt.Errorf("failed to unmarshal MCP headers: %w", err)
		}
		servers = append(servers, &server)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error during MCP servers rows scan: %w", err)
	}
	return servers, nil
}

// mcpSecretAAD binds an encrypted env/header value to its server, field and key. Server names and
// keys are free-form, so both are quoted: with a bare ":" separator, server "a:env" header "k" and
// server "a" env key "headers:k" would share an AAD and their ciphertexts could be swapped.
func mcpSecretAAD(serverName, field, key string) string {
	return fmt.Sprintf("mcp_server:%q:%s:%q", serverName, field, key)
}

func (r *MCPServerRepository) marshalEncryptedMap(serverName, field string, m map[string]string) (string, error) {
	if len(m) == 0 {
		return "{}", nil
	}
	toStore := make(map[string]string, len(m))
	for k, v := range m {
		if r.encryptor != nil && v != "" {
			enc, err := r.encryptor.Encrypt(v, mcpSecretAAD(serverName, field, k))
			if err != nil {
				return "", err
			}
			toStore[k] = enc
		} else {
			toStore[k] = v
		}
	}
	b, err := json.Marshal(toStore)
	if err != nil {
		return "", err
	}
	return string(b), nil
}

func (r *MCPServerRepository) unmarshalDecryptedMap(serverName, field, rawJSON string) (map[string]string, error) {
	if rawJSON == "" || rawJSON == "{}" || rawJSON == "null" {
		return nil, nil
	}
	var raw map[string]string
	if err := json.Unmarshal([]byte(rawJSON), &raw); err != nil {
		return nil, err
	}
	if len(raw) == 0 {
		return nil, nil
	}
	out := make(map[string]string, len(raw))
	for k, v := range raw {
		if r.encryptor != nil && v != "" {
			dec, err := r.encryptor.Decrypt(v, mcpSecretAAD(serverName, field, k))
			switch {
			case err == nil:
				out[k] = dec
			case errors.Is(err, usecase.ErrSecretNotEncrypted):
				out[k] = v
			default:
				slog.Error("failed to decrypt MCP server secret; clearing value", "server", serverName, "field", field, "key", k, "err", err)
				out[k] = ""
			}
		} else {
			out[k] = v
		}
	}
	return out, nil
}

// DeleteServer removes an MCP server configuration.
func (r *MCPServerRepository) DeleteServer(ctx context.Context, name string) error {
	query := `
DELETE FROM mcp_servers
WHERE name = ?;
`
	res, err := r.db.ExecContext(ctx, query, name)
	if err != nil {
		return fmt.Errorf("failed to delete MCP server: %w", err)
	}
	rowsAffected, err := res.RowsAffected()
	if err != nil {
		return fmt.Errorf("failed to check rows affected: %w", err)
	}
	if rowsAffected == 0 {
		return domain.ErrMcpServerNotFound
	}
	return nil
}
