// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package mcp

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"os"
	"os/exec"
	"slices"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

// maxStdioMessageBytes bounds a single JSON-RPC message read from the server's stdout. A larger
// line is discarded (and logged) instead of killing the reader, so the server stays usable.
const maxStdioMessageBytes = 32 << 20

var (
	errStdioLineTooLong = errors.New("mcp stdio message exceeds the size limit")
	errProcessExited    = errors.New("mcp server process terminated unexpectedly")
)

// stdioWrite is one message queued for the stdin writer goroutine.
type stdioWrite struct {
	data []byte
	done chan error // buffered, receives the write result
}

// StdioClient manages the lifecycle and JSON-RPC communication over stdin/stdout of a subprocess.
type StdioClient struct {
	server *domain.MCPServer
	cmd    *exec.Cmd
	stdin  io.WriteCloser
	stdout io.ReadCloser
	stderr io.ReadCloser

	mu       sync.Mutex
	pending  map[int64]chan *JsonRpcResponse
	nextID   atomic.Int64
	stopChan chan struct{}
	running  bool
	wg       sync.WaitGroup  // stdout/stderr readers
	exited   chan struct{}   // closed once the process has exited and been reaped
	writes   chan stdioWrite // consumed only by writeLoop; see write
}

// NewStdioClient initializes a new StdioClient.
func NewStdioClient(server *domain.MCPServer) *StdioClient {
	return &StdioClient{
		server:   server,
		pending:  make(map[int64]chan *JsonRpcResponse),
		stopChan: make(chan struct{}),
	}
}

// Start launches the subprocess and starts background I/O readers.
func (c *StdioClient) Start(ctx context.Context) error {
	c.mu.Lock()
	if c.running {
		c.mu.Unlock()
		return nil
	}
	c.mu.Unlock()

	if err := ctx.Err(); err != nil {
		return err
	}

	// The process lives until Stop, not until the caller's ctx ends: binding it to the request
	// context (exec.CommandContext) killed every server as soon as the boot sync or RPC returned.
	// #nosec G204 -- MCP stdio transport requires spawning configured server executable with its args
	c.cmd = exec.Command(c.server.ExecutionPath, c.server.Args...)
	c.cmd.Env = buildStdioEnvironment(c.server.Env)
	PrepareCmdSysProcAttr(c.cmd)

	stdin, err := c.cmd.StdinPipe()
	if err != nil {
		return fmt.Errorf("failed to open stdin pipe: %w", err)
	}
	stdout, err := c.cmd.StdoutPipe()
	if err != nil {
		return fmt.Errorf("failed to open stdout pipe: %w", err)
	}
	stderr, err := c.cmd.StderrPipe()
	if err != nil {
		return fmt.Errorf("failed to open stderr pipe: %w", err)
	}

	c.stdin = stdin
	c.stdout = stdout
	c.stderr = stderr

	if err := c.cmd.Start(); err != nil {
		return fmt.Errorf("failed to start process: %w", err)
	}

	if err := RegisterProcessLifecycle(c.cmd); err != nil {
		slog.Warn("MCP process lifecycle registration failed", "server", c.server.Name, "error", err)
	}

	c.mu.Lock()
	c.running = true
	c.exited = make(chan struct{})
	c.writes = make(chan stdioWrite)
	exited, writes := c.exited, c.writes
	c.mu.Unlock()

	go c.writeLoop(writes, exited)

	// Non-blocking consumption of stderr to print logs safely
	c.wg.Add(1)
	go func() {
		defer c.wg.Done()
		scanner := bufio.NewScanner(c.stderr)
		for scanner.Scan() {
			slog.Debug("MCP server stderr", "server", c.server.Name, "line", scanner.Text())
		}
		if err := scanner.Err(); err != nil {
			slog.Warn("MCP server stderr read error", "server", c.server.Name, "error", err)
		}
	}()

	// Non-blocking consumption of stdout to dispatch JSON-RPC response payloads
	c.wg.Add(1)
	go func() {
		defer func() {
			c.wg.Done()
			c.mu.Lock()
			c.running = false
			for _, ch := range c.pending {
				close(ch)
			}
			clear(c.pending)
			c.mu.Unlock()
		}()
		// Not a bufio.Scanner: its 64 KB token limit killed the reader on any larger response
		// (e.g. a big read_file), leaving the server running but unusable.
		reader := bufio.NewReaderSize(c.stdout, 64*1024)
		for {
			data, err := readLine(reader, maxStdioMessageBytes)
			if errors.Is(err, errStdioLineTooLong) {
				slog.Warn("MCP stdout message exceeded size limit and was discarded", "server", c.server.Name, "max_bytes", maxStdioMessageBytes)
				continue
			}
			if err != nil {
				if !errors.Is(err, io.EOF) && !errors.Is(err, os.ErrClosed) {
					slog.Warn("MCP stdout read error", "server", c.server.Name, "error", err)
				}
				break
			}
			if len(bytes.TrimSpace(data)) == 0 {
				continue
			}
			var resp JsonRpcResponse
			if err := json.Unmarshal(data, &resp); err != nil {
				slog.Warn("MCP stdout JSON-RPC parse error", "server", c.server.Name, "error", err, "bytes", len(data))
				continue
			}

			var idInt int64
			switch idVal := resp.ID.(type) {
			case float64:
				idInt = int64(idVal)
			case int64:
				idInt = idVal
			case int:
				idInt = int64(idVal)
			default:
				// Notification frame or invalid/null id, continue scanning
				continue
			}

			c.mu.Lock()
			ch, ok := c.pending[idInt]
			c.mu.Unlock()

			if ok {
				select {
				case ch <- &resp:
				default:
				}
			}
		}
	}()

	// Reaper: Wait must only run after the pipes are drained, and must always run so a process that
	// exits on its own is not left as a zombie.
	go func() {
		c.wg.Wait()
		_ = c.cmd.Wait()
		close(c.exited)
	}()

	return nil
}

// Alive reports whether the subprocess is running and its stdout is still being read.
func (c *StdioClient) Alive() bool {
	c.mu.Lock()
	defer c.mu.Unlock()
	return c.running
}

// Done returns a channel closed once the subprocess has exited and been reaped.
// It returns nil before Start.
func (c *StdioClient) Done() <-chan struct{} {
	c.mu.Lock()
	defer c.mu.Unlock()
	return c.exited
}

// Stop sends EOF signal to subprocess, waits for graceful shutdown, or terminates it if it hangs.
func (c *StdioClient) Stop(ctx context.Context) error {
	c.mu.Lock()
	if !c.running {
		c.mu.Unlock()
		return nil
	}
	c.running = false
	c.mu.Unlock()

	close(c.stopChan)
	_ = c.stdin.Close()

	// Give the server a chance to exit on stdin EOF, then kill its whole process group.
	select {
	case <-c.exited:
	case <-time.After(1 * time.Second):
		_ = KillProcessGroup(c.cmd)
		select {
		case <-c.exited:
		case <-time.After(2 * time.Second):
			return fmt.Errorf("mcp server %q did not exit after being killed", c.server.Name)
		}
	case <-ctx.Done():
		_ = KillProcessGroup(c.cmd)
		return ctx.Err()
	}
	return nil
}

func (c *StdioClient) callRPC(ctx context.Context, method string, params any) (*JsonRpcResponse, error) {
	c.mu.Lock()
	if !c.running {
		c.mu.Unlock()
		return nil, errors.New("client is not running")
	}
	c.mu.Unlock()

	id := c.nextID.Add(1)
	ch := make(chan *JsonRpcResponse, 1)

	c.mu.Lock()
	c.pending[id] = ch
	c.mu.Unlock()

	defer func() {
		c.mu.Lock()
		delete(c.pending, id)
		c.mu.Unlock()
	}()

	req := JsonRpcRequest{
		JsonRpc: "2.0",
		Method:  method,
		Params:  params,
		ID:      id,
	}

	reqData, err := json.Marshal(req)
	if err != nil {
		return nil, fmt.Errorf("failed to marshal JSON-RPC request: %w", err)
	}
	reqData = append(reqData, '\n')

	if err := c.write(ctx, reqData); err != nil {
		return nil, err
	}

	select {
	case resp, ok := <-ch:
		if !ok {
			return nil, errProcessExited
		}
		return resp, nil
	case <-ctx.Done():
		return nil, ctx.Err()
	}
}

func (c *StdioClient) notifyRPC(ctx context.Context, method string, params any) error {
	c.mu.Lock()
	if !c.running {
		c.mu.Unlock()
		return errors.New("client is not running")
	}
	c.mu.Unlock()

	req := JsonRpcRequest{
		JsonRpc: "2.0",
		Method:  method,
		Params:  params,
	}

	reqData, err := json.Marshal(req)
	if err != nil {
		return fmt.Errorf("failed to marshal JSON-RPC notification: %w", err)
	}
	reqData = append(reqData, '\n')

	return c.write(ctx, reqData)
}

// write hands data to writeLoop, the only goroutine that writes to stdin. Writing under c.mu (which
// the stdout reader also needs) could deadlock against a server blocked on a full stdout pipe, and
// a blocking pipe write ignores ctx; queueing it lets the caller give up when ctx ends instead.
func (c *StdioClient) write(ctx context.Context, data []byte) error {
	c.mu.Lock()
	writes, exited := c.writes, c.exited
	c.mu.Unlock()
	if writes == nil {
		return errors.New("client is not running")
	}

	w := stdioWrite{data: data, done: make(chan error, 1)}
	select {
	case writes <- w:
	case <-ctx.Done():
		return ctx.Err()
	case <-exited:
		return errProcessExited
	}
	select {
	case err := <-w.done:
		if err != nil {
			return fmt.Errorf("failed to write to process stdin: %w", err)
		}
		return nil
	case <-ctx.Done():
		return ctx.Err()
	case <-exited:
		return errProcessExited
	}
}

// writeLoop serializes every stdin write. A write to a server that stopped reading blocks here,
// not in a caller; Stop closing stdin, or the process exiting, unblocks it.
func (c *StdioClient) writeLoop(writes <-chan stdioWrite, exited <-chan struct{}) {
	for {
		select {
		case w := <-writes:
			_, err := c.stdin.Write(w.data)
			w.done <- err
		case <-exited:
			return
		}
	}
}

// readLine returns the next line from r without its trailing newline, holding at most maxBytes. A
// longer line is consumed to its end and reported as errStdioLineTooLong so the caller can resync
// on the next message instead of giving up.
func readLine(r *bufio.Reader, maxBytes int) ([]byte, error) {
	var line []byte
	tooLong := false
	for {
		chunk, err := r.ReadSlice('\n')
		if !tooLong {
			// Allow room for a "\r\n" terminator; the limit applies to the content, checked below.
			if len(line)+len(chunk) > maxBytes+2 {
				tooLong, line = true, nil
			} else {
				line = append(line, chunk...)
			}
		}
		switch {
		case err == nil:
			line = bytes.TrimRight(line, "\r\n")
			if tooLong || len(line) > maxBytes {
				return nil, errStdioLineTooLong
			}
			return line, nil
		case errors.Is(err, bufio.ErrBufferFull):
			continue
		default:
			// EOF or read error: flush a final unterminated line first, report the error next call.
			if !tooLong && len(line) > 0 {
				return line, nil
			}
			return nil, err
		}
	}
}

// Initialize performs the MCP protocol initialization handshake.
func (c *StdioClient) Initialize(ctx context.Context) error {
	initParams := InitializeParams{
		ProtocolVersion: "2024-11-05",
		Capabilities:    ClientCapabilities{},
		ClientInfo: ImplementationInfo{
			Name:    "jun-harness",
			Version: "0.1.0",
		},
	}

	resp, err := c.callRPC(ctx, "initialize", initParams)
	if err != nil {
		return fmt.Errorf("mcp initialize failed: %w", err)
	}
	if resp.Error != nil {
		return fmt.Errorf("mcp initialize error (%d): %s", resp.Error.Code, resp.Error.Message)
	}

	// Send notifications/initialized
	if err := c.notifyRPC(ctx, "notifications/initialized", map[string]any{}); err != nil {
		return fmt.Errorf("failed to send initialized notification: %w", err)
	}

	return nil
}

// ListTools queries the MCP server for available tool definitions via "tools/list".
func (c *StdioClient) ListTools(ctx context.Context) ([]domain.ToolDefinition, error) {
	resp, err := c.callRPC(ctx, "tools/list", map[string]any{})
	if err != nil {
		return nil, fmt.Errorf("mcp tools/list failed: %w", err)
	}
	if resp.Error != nil {
		return nil, fmt.Errorf("mcp tools/list error (%d): %s", resp.Error.Code, resp.Error.Message)
	}

	var result ListToolsResult
	if err := json.Unmarshal(resp.Result, &result); err != nil {
		return nil, fmt.Errorf("failed to unmarshal tools/list result: %w", err)
	}

	var tools []domain.ToolDefinition
	for _, t := range result.Tools {
		tools = append(tools, domain.ToolDefinition{
			Name:        t.Name,
			Description: t.Description,
			InputSchema: string(t.InputSchema),
		})
	}
	return tools, nil
}

// Execute performs a JSON-RPC "tools/call" method call blocking until response is received or context times out.
func (c *StdioClient) Execute(ctx context.Context, toolName string, arguments string) (*usecase.MCPResult, error) {
	var rawArgs json.RawMessage
	if arguments != "" {
		rawArgs = json.RawMessage(arguments)
	}

	params := CallToolParams{
		Name:      toolName,
		Arguments: rawArgs,
	}

	resp, err := c.callRPC(ctx, "tools/call", params)
	if err != nil {
		return nil, err
	}
	if resp.Error != nil {
		return &usecase.MCPResult{
			Content: fmt.Sprintf("MCP Error (%d): %s", resp.Error.Code, resp.Error.Message),
			IsError: true,
		}, nil
	}

	var result CallToolResult
	if err := json.Unmarshal(resp.Result, &result); err != nil {
		return nil, fmt.Errorf("failed to unmarshal call tool result: %w", err)
	}

	texts := make([]string, len(result.Content))
	for i, item := range result.Content {
		texts[i] = item.Text
	}
	fullContent := strings.Join(texts, "\n")

	return &usecase.MCPResult{
		Content: fullContent,
		IsError: result.IsError,
	}, nil
}

func buildStdioEnvironment(extra map[string]string) []string {
	env := secureEnvironment()
	if len(extra) == 0 {
		return env
	}

	var keys []string
	for k := range extra {
		if !domain.IsBlockedEnvKey(k) {
			keys = append(keys, k)
		}
	}
	slices.Sort(keys)

	for _, k := range keys {
		val := extra[k]
		if strings.ContainsRune(val, 0) {
			continue
		}
		env = append(env, strings.TrimSpace(k)+"="+val)
	}
	return env
}

func secureEnvironment() []string {
	whitelist := []string{
		"PATH",
		"HOME",
		"USER",
		"LOGNAME",
		"TEMP",
		"TMPDIR",
		"LANG",
		"LC_ALL",
		"TERM",
	}

	var secureEnv []string
	for _, key := range whitelist {
		if val, exists := os.LookupEnv(key); exists {
			secureEnv = append(secureEnv, key+"="+val)
		}
	}
	return secureEnv
}
