// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package usecase

import (
	"encoding/json"
	"fmt"
	"unicode/utf8"

	"github.com/devherik/jun/harness/core/domain"
)

// ContextPolicy defines the bounds and pruning behavior for conversation history
// before it is transmitted to LLM provider endpoints.
type ContextPolicy struct {
	// MaxToolResultChars defines the maximum character length for any tool output in the active turn.
	// If <= 0, defaults to 4000 (~1000 tokens).
	MaxToolResultChars int

	// MaxHistoricalToolResultChars defines the maximum character length for tool outputs
	// from previous (already concluded) turns. If <= 0, defaults to 500.
	MaxHistoricalToolResultChars int

	// MaxHistoricalToolCallArgsChars defines the maximum character length for JSON arguments
	// inside AGENT tool_call: messages from previous turns. If <= 0, defaults to 500.
	MaxHistoricalToolCallArgsChars int

	// MaxHistoryTokens defines the maximum estimated token budget for the conversation history window.
	// If 0, defaults to 8000 (~32KB). If -1, token budget trimming is disabled.
	MaxHistoryTokens int

	// MaxRecentMessages defines the maximum number of recent messages to keep in the sliding window.
	// If 0, defaults to 30. If -1, sliding window is disabled.
	MaxRecentMessages int

	// PreserveFirstUserMessage keeps the initial user prompt as an anchor when sliding window is applied.
	PreserveFirstUserMessage bool

	// MinToolPacingDurationMs defines the minimum duration floor between rapid tool completions.
	// Prevents token-bucket burst rejections when local tools run in sub-millisecond timeframes.
	// If 0, defaults to 300ms. If -1, pacing is disabled.
	MinToolPacingDurationMs int
}

// DefaultContextPolicy returns the recommended configuration for context management.
func DefaultContextPolicy() ContextPolicy {
	return ContextPolicy{
		MaxToolResultChars:             4000,
		MaxHistoricalToolResultChars:   500,
		MaxHistoricalToolCallArgsChars: 500,
		MaxHistoryTokens:               8000,
		MaxRecentMessages:              30,
		PreserveFirstUserMessage:       true,
		MinToolPacingDurationMs:        300,
	}
}

func cutUTF8Prefix(s string, limit int) string {
	if len(s) <= limit {
		return s
	}
	cut := limit
	for cut > 0 && !utf8.RuneStart(s[cut]) {
		cut--
	}
	return s[:cut]
}

// SanitizeHistoryForLLM produces a sanitized, bounded projection of conversation history
// suitable for LLM APIs without modifying or mutating the original domain.Message objects in history.
func SanitizeHistoryForLLM(history []*domain.Message, policy ContextPolicy) []*domain.Message {
	if len(history) == 0 {
		return nil
	}

	maxToolChars := policy.MaxToolResultChars
	if maxToolChars <= 0 {
		maxToolChars = 4000
	}

	maxHistoricalToolChars := policy.MaxHistoricalToolResultChars
	if maxHistoricalToolChars <= 0 {
		maxHistoricalToolChars = 500
	}

	maxHistoricalArgsChars := policy.MaxHistoricalToolCallArgsChars
	if maxHistoricalArgsChars <= 0 {
		maxHistoricalArgsChars = 500
	}

	maxTokens := policy.MaxHistoryTokens
	if maxTokens == 0 {
		maxTokens = 8000
	}

	maxRecent := policy.MaxRecentMessages
	if maxRecent == 0 {
		maxRecent = 30
	}

	// 1. Identify the boundary between historical completed turns and the active turn.
	// The active turn begins at the last SenderUser message.
	lastUserIdx := -1
	for i := len(history) - 1; i >= 0; i-- {
		if history[i].Sender == domain.SenderUser {
			lastUserIdx = i
			break
		}
	}

	// 2. Perform payload truncation and collapsing.
	sanitized := make([]*domain.Message, 0, len(history))
	for i, msg := range history {
		isActiveTurn := (lastUserIdx >= 0 && i > lastUserIdx)

		if msg.Sender == domain.SenderTool {
			limit := maxHistoricalToolChars
			if isActiveTurn {
				limit = maxToolChars
			}

			if len(msg.Content) > limit {
				prefix := cutUTF8Prefix(msg.Content, limit)
				truncatedContent := prefix + fmt.Sprintf(
					"\n\n[TRUNCATED: Showing first %d of %d characters. Full output preserved in local database.]",
					limit,
					len(msg.Content),
				)
				cloned := *msg
				cloned.Content = truncatedContent
				sanitized = append(sanitized, &cloned)
				continue
			}
		} else if domain.IsToolCallMessage(msg) {
			limit := maxHistoricalArgsChars
			if isActiveTurn {
				limit = maxToolChars
			}

			if payload, err := domain.ParseToolCallMessage(msg); err == nil && len(payload.Args) > limit {
				rawArgs := string(payload.Args)
				prefix := cutUTF8Prefix(rawArgs, limit)
				truncatedArgsJSON, err := json.Marshal(map[string]any{
					"_truncated": fmt.Sprintf("%s... [TRUNCATED: %d chars]", prefix, len(rawArgs)),
				})
				if err == nil {
					if formatted, fmtErr := domain.FormatToolCallContent(domain.ToolCallPayload{
						Name:             payload.Name,
						Args:             truncatedArgsJSON,
						ThoughtSignature: payload.ThoughtSignature,
					}); fmtErr == nil {
						cloned := *msg
						cloned.Content = formatted
						sanitized = append(sanitized, &cloned)
						continue
					}
				}
			}
		}

		sanitized = append(sanitized, msg)
	}

	// 3. Determine sliding window start index from message count and token budget.
	startIdx := 0
	if maxRecent > 0 && len(sanitized) > maxRecent {
		startIdx = len(sanitized) - maxRecent
	}

	if maxTokens > 0 && len(sanitized) > 1 {
		usedTokens := 0
		tokenStartIdx := 0
		for i := len(sanitized) - 1; i >= startIdx; i-- {
			msgTokens := domain.CalculateEstimatedTokens(sanitized[i].Content)
			// Always include at least the most recent message so the active step can proceed.
			if i < len(sanitized)-1 && usedTokens+msgTokens > maxTokens {
				tokenStartIdx = i + 1
				break
			}
			usedTokens += msgTokens
		}
		if tokenStartIdx > startIdx {
			startIdx = tokenStartIdx
		}
	}

	// 4. Apply window trimming and atomic tool pairing if history was cut.
	if startIdx > 0 {
		// Atomic Tool Pairing: Ensure we don't start the window on an orphaned TOOL message
		if sanitized[startIdx].Sender == domain.SenderTool {
			if startIdx > 0 && domain.IsToolCallMessage(sanitized[startIdx-1]) {
				// Shift back to include the corresponding tool_call
				startIdx--
			} else {
				// Shift forward to skip the orphaned tool response
				startIdx++
			}
		}

		// Double check bounds
		if startIdx < 0 {
			startIdx = 0
		} else if startIdx >= len(sanitized) {
			startIdx = len(sanitized) - 1
		}

		window := sanitized[startIdx:]

		// Preserve the first user message if requested and it was truncated out of the window
		if policy.PreserveFirstUserMessage && startIdx > 0 {
			var firstUserMsg *domain.Message
			for i := range startIdx {
				if sanitized[i].Sender == domain.SenderUser {
					firstUserMsg = sanitized[i]
					break
				}
			}
			if firstUserMsg != nil {
				window = append([]*domain.Message{firstUserMsg}, window...)
			}
		}

		return window
	}

	return sanitized
}
