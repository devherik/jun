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
	"log/slog"
	"net"
	"net/http"
	"net/url"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

// SSEClient handles the lifecycle and communications of a Server-Sent Events based MCP server.
type SSEClient struct {
	server *domain.MCPServer
	client *http.Client

	mu            sync.Mutex
	running       bool
	postURL       string
	pending       map[int64]chan *JsonRpcResponse
	nextID        atomic.Int64
	stopChan      chan struct{}
	readyChan     chan struct{}
	streamDone    chan struct{} // closed when listenStream returns
	streamErr     error         // why the stream ended, if it did before becoming ready
	wg            sync.WaitGroup
	sessionCtx    context.Context
	sessionCancel context.CancelFunc
}

// NewSSEClient initializes a new SSEClient.
func NewSSEClient(server *domain.MCPServer) *SSEClient {
	return &SSEClient{
		server: server,
		// No overall timeout (the event stream stays open), but connecting, TLS and waiting for
		// response headers are bounded; POSTs are additionally bounded by the caller's ctx.
		client: &http.Client{Transport: &http.Transport{
			Proxy:                 http.ProxyFromEnvironment,
			DialContext:           (&net.Dialer{Timeout: 10 * time.Second, KeepAlive: 30 * time.Second}).DialContext,
			TLSHandshakeTimeout:   10 * time.Second,
			ResponseHeaderTimeout: 30 * time.Second,
			IdleConnTimeout:       90 * time.Second,
		}},
		pending:   make(map[int64]chan *JsonRpcResponse),
		stopChan:  make(chan struct{}),
		readyChan: make(chan struct{}),
	}
}

// Start opens the event-stream GET connection and blocks until the session endpoint is received.
func (c *SSEClient) Start(ctx context.Context) error {
	c.mu.Lock()
	if c.running {
		c.mu.Unlock()
		return nil
	}
	c.running = true
	c.sessionCtx, c.sessionCancel = context.WithCancel(context.Background())
	c.streamDone = make(chan struct{})
	streamDone := c.streamDone
	c.mu.Unlock()

	c.wg.Add(1)
	go c.listenStream()

	select {
	case <-c.readyChan:
		return nil
	case <-streamDone:
		// The stream failed or was refused before announcing its endpoint: report why right away
		// instead of waiting out the 10 s initialization timeout.
		_ = c.Stop(ctx)
		c.mu.Lock()
		err := c.streamErr
		c.mu.Unlock()
		if err == nil {
			err = errors.New("SSE stream closed before the session endpoint was received")
		}
		return err
	case <-time.After(10 * time.Second):
		_ = c.Stop(ctx)
		return errors.New("timeout waiting for SSE endpoint initialization")
	case <-ctx.Done():
		_ = c.Stop(ctx)
		return ctx.Err()
	}
}

// Alive reports whether the event stream is still open.
func (c *SSEClient) Alive() bool {
	c.mu.Lock()
	defer c.mu.Unlock()
	return c.running
}

// Stop shuts down the event-stream and cancels the active HTTP context.
func (c *SSEClient) Stop(ctx context.Context) error {
	c.mu.Lock()
	if !c.running {
		c.mu.Unlock()
		return nil
	}
	c.running = false
	c.sessionCancel()
	c.mu.Unlock()

	c.wg.Wait()
	return nil
}

func (c *SSEClient) listenStream() {
	defer func() {
		c.wg.Done()
		c.mu.Lock()
		c.running = false
		for _, ch := range c.pending {
			close(ch)
		}
		clear(c.pending)
		close(c.streamDone)
		c.mu.Unlock()
	}()
	fail := func(err error) {
		slog.Error("MCP SSE error", "server", c.server.Name, "error", err)
		c.mu.Lock()
		if c.streamErr == nil {
			c.streamErr = err
		}
		c.mu.Unlock()
	}

	req, err := http.NewRequestWithContext(c.sessionCtx, "GET", c.server.ExecutionPath, nil)
	if err != nil {
		fail(fmt.Errorf("failed to create SSE request: %w", err))
		return
	}
	c.applyHeaders(req)
	req.Header.Set("Accept", "text/event-stream")

	resp, err := c.client.Do(req)
	if err != nil {
		fail(fmt.Errorf("failed to connect to SSE stream: %w", err))
		return
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		fail(fmt.Errorf("SSE stream returned status %d", resp.StatusCode))
		return
	}

	reader := bufio.NewReader(resp.Body)
	var currentEvent string
	var dataBuffer bytes.Buffer

	for {
		select {
		case <-c.sessionCtx.Done():
			return
		default:
		}

		line, err := reader.ReadString('\n')
		if err != nil {
			if !errors.Is(err, context.Canceled) {
				slog.Warn("MCP SSE stream connection closed", "server", c.server.Name, "error", err)
			}
			return
		}

		line = strings.TrimSuffix(line, "\n")
		line = strings.TrimSuffix(line, "\r")

		if line == "" {
			c.handleSSEEvent(currentEvent, dataBuffer.String())
			currentEvent = ""
			dataBuffer.Reset()
			continue
		}

		if strings.HasPrefix(line, "event:") {
			currentEvent = strings.TrimSpace(strings.TrimPrefix(line, "event:"))
		} else if strings.HasPrefix(line, "data:") {
			dataBuffer.WriteString(strings.TrimPrefix(line, "data:"))
		}
	}
}

func (c *SSEClient) handleSSEEvent(event, data string) {
	data = strings.TrimSpace(data)
	if data == "" {
		return
	}

	switch event {
	case "endpoint":
		c.mu.Lock()
		base, err := url.Parse(c.server.ExecutionPath)
		if err != nil {
			c.mu.Unlock()
			return
		}
		ref, err := url.Parse(data)
		if err != nil {
			c.mu.Unlock()
			return
		}
		resolved := base.ResolveReference(ref)
		// The announced endpoint receives every tool call and its arguments: the MCP spec requires
		// it to be on the same origin as the stream. Refuse it and end the session otherwise.
		if resolved.Scheme != base.Scheme || resolved.Host != base.Host {
			if c.streamErr == nil {
				c.streamErr = fmt.Errorf("refusing SSE endpoint %q: not the same origin as %s://%s", resolved.Redacted(), base.Scheme, base.Host)
			}
			c.sessionCancel()
			c.mu.Unlock()
			return
		}
		c.postURL = resolved.String()
		c.mu.Unlock()

		select {
		case <-c.readyChan:
		default:
			close(c.readyChan)
		}

	case "message":
		var resp JsonRpcResponse
		if err := json.Unmarshal([]byte(data), &resp); err != nil {
			slog.Warn("MCP SSE JSON-RPC parse error", "server", c.server.Name, "error", err)
			return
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
			return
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
}

func (c *SSEClient) callRPC(ctx context.Context, method string, params any) (*JsonRpcResponse, error) {
	c.mu.Lock()
	if !c.running || c.postURL == "" {
		c.mu.Unlock()
		return nil, errors.New("SSE client is not running or not ready")
	}
	postURL := c.postURL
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

	reqPayload := JsonRpcRequest{
		JsonRpc: "2.0",
		Method:  method,
		Params:  params,
		ID:      id,
	}

	reqData, err := json.Marshal(reqPayload)
	if err != nil {
		return nil, fmt.Errorf("failed to marshal JSON-RPC request: %w", err)
	}

	req, err := http.NewRequestWithContext(ctx, "POST", postURL, bytes.NewBuffer(reqData))
	if err != nil {
		return nil, fmt.Errorf("failed to create POST request: %w", err)
	}
	c.applyHeaders(req)
	req.Header.Set("Content-Type", "application/json")

	resp, err := c.client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("failed to POST request: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK && resp.StatusCode != http.StatusAccepted {
		return nil, fmt.Errorf("bad response status: %d", resp.StatusCode)
	}

	select {
	case r, ok := <-ch:
		if !ok {
			return nil, errors.New("SSE connection closed unexpectedly")
		}
		return r, nil
	case <-ctx.Done():
		return nil, ctx.Err()
	}
}

func (c *SSEClient) notifyRPC(ctx context.Context, method string, params any) error {
	c.mu.Lock()
	if !c.running || c.postURL == "" {
		c.mu.Unlock()
		return errors.New("SSE client is not running or not ready")
	}
	postURL := c.postURL
	c.mu.Unlock()

	reqPayload := JsonRpcRequest{
		JsonRpc: "2.0",
		Method:  method,
		Params:  params,
	}

	reqData, err := json.Marshal(reqPayload)
	if err != nil {
		return fmt.Errorf("failed to marshal JSON-RPC notification: %w", err)
	}

	req, err := http.NewRequestWithContext(ctx, "POST", postURL, bytes.NewBuffer(reqData))
	if err != nil {
		return fmt.Errorf("failed to create POST notification: %w", err)
	}
	c.applyHeaders(req)
	req.Header.Set("Content-Type", "application/json")

	resp, err := c.client.Do(req)
	if err != nil {
		return fmt.Errorf("failed to POST notification: %w", err)
	}
	defer resp.Body.Close()

	return nil
}

func (c *SSEClient) applyHeaders(req *http.Request) {
	if c.server == nil || len(c.server.Headers) == 0 {
		return
	}
	for k, v := range c.server.Headers {
		if domain.IsBlockedHeaderKey(k) || strings.ContainsAny(v, "\r\n\x00") {
			continue
		}
		req.Header.Set(strings.TrimSpace(k), v)
	}
}

// Initialize performs the MCP protocol initialization handshake over SSE.
func (c *SSEClient) Initialize(ctx context.Context) error {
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
func (c *SSEClient) ListTools(ctx context.Context) ([]domain.ToolDefinition, error) {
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

// Execute performs an HTTP POST carrying JSON-RPC data, matching response parsed from the background SSE stream.
func (c *SSEClient) Execute(ctx context.Context, toolName string, arguments string) (*usecase.MCPResult, error) {
	var rawArgs json.RawMessage
	if arguments != "" {
		rawArgs = json.RawMessage(arguments)
	}

	params := CallToolParams{
		Name:      toolName,
		Arguments: rawArgs,
	}

	r, err := c.callRPC(ctx, "tools/call", params)
	if err != nil {
		return nil, err
	}
	if r.Error != nil {
		return &usecase.MCPResult{
			Content: fmt.Sprintf("MCP Error (%d): %s", r.Error.Code, r.Error.Message),
			IsError: true,
		}, nil
	}

	var result CallToolResult
	if err := json.Unmarshal(r.Result, &result); err != nil {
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
