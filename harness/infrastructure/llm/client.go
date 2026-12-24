// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package llm

import (
	"context"
	"fmt"
	"net"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/devherik/jun/harness/core/domain"
	"github.com/devherik/jun/harness/core/usecase"
)

// NewDefaultHTTPClient creates an http.Client configured with resilient timeouts and connection pooling.
//
// Streaming requests should not bound total elapsed time via http.Client.Timeout, but transport-level
// operations (connect, TLS handshake, header arrival, and idle pooled connections) are strictly bounded.
func NewDefaultHTTPClient() *http.Client {
	return &http.Client{
		Transport: &http.Transport{
			Proxy: http.ProxyFromEnvironment,
			DialContext: (&net.Dialer{
				Timeout:   15 * time.Second,
				KeepAlive: 30 * time.Second,
			}).DialContext,
			TLSHandshakeTimeout:   10 * time.Second,
			ResponseHeaderTimeout: 30 * time.Second,
			IdleConnTimeout:       90 * time.Second,
			ExpectContinueTimeout: 1 * time.Second,
			MaxIdleConns:          100,
			MaxIdleConnsPerHost:   10,
		},
	}
}

// Client implements the usecase.LLMClient interface by routing requests to decoupled provider strategies.
type Client struct {
	mu         sync.RWMutex
	httpClient *http.Client
	providers  map[domain.LLMProvider]Provider
}

// NewClient creates a new Client instance configured with standard default providers and resilient transport.
func NewClient() *Client {
	return NewClientWithHTTPClient(NewDefaultHTTPClient())
}

// NewClientWithHTTPClient creates a new Client instance using a specific http.Client.
func NewClientWithHTTPClient(httpClient *http.Client) *Client {
	if httpClient == nil {
		httpClient = NewDefaultHTTPClient()
	}
	c := &Client{
		httpClient: httpClient,
		providers:  make(map[domain.LLMProvider]Provider),
	}
	c.providers[domain.ProviderGemini] = NewGeminiProvider(httpClient)
	c.providers[domain.ProviderOllama] = NewOllamaProvider(httpClient)
	return c
}

// RegisterProvider registers or overrides a Provider strategy for a given provider type.
func (c *Client) RegisterProvider(prov domain.LLMProvider, p Provider) {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.providers[domain.LLMProvider(strings.ToUpper(string(prov)))] = p
}

// Provider retrieves a registered Provider implementation.
func (c *Client) Provider(prov domain.LLMProvider) (Provider, bool) {
	c.mu.RLock()
	defer c.mu.RUnlock()
	p, ok := c.providers[domain.LLMProvider(strings.ToUpper(string(prov)))]
	return p, ok
}

// Generate routes content generation requests to the registered model provider strategy.
func (c *Client) Generate(
	ctx context.Context,
	provider *domain.LLMProviderConfig,
	modelName string,
	systemInstruction string,
	history []*domain.Message,
	tools []domain.ToolDefinition,
	onToken usecase.TokenStreamFunc,
) (*usecase.LLMDecision, error) {
	provType := domain.LLMProvider(strings.ToUpper(string(provider.Provider)))

	c.mu.RLock()
	p, ok := c.providers[provType]
	c.mu.RUnlock()

	if !ok {
		return nil, fmt.Errorf("unsupported provider: %q", provider.Provider)
	}

	// Apply default fallback models if not explicitly specified
	if modelName == "" {
		switch provType {
		case domain.ProviderGemini:
			modelName = "gemini-2.0-flash"
		case domain.ProviderOllama:
			modelName = "llama3.1"
		}
	}

	return p.Generate(ctx, provider, modelName, systemInstruction, history, tools, onToken)
}
