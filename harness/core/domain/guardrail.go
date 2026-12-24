// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

import (
	"encoding/json"
	"errors"
	"fmt"
	"regexp"
	"strings"
)

var (
	ErrPromptInjectionDetected = errors.New("guardrail violation: prompt injection attempt detected")
	ErrTokenLimitExceeded      = errors.New("guardrail violation: content exceeds token limit")
)

// CalculateEstimatedTokens calculates estimated tokens using the formula: raw_text / 4 (ceil).
func CalculateEstimatedTokens(text string) int {
	if len(text) == 0 {
		return 0
	}
	return (len(text) + 3) / 4
}

// AttachmentBlock represents an extracted attachment envelope from a user prompt.
type AttachmentBlock struct {
	Name    string
	Content string
	Tokens  int
}

var (
	// Standard instruction override patterns
	instructionOverrideRegex = regexp.MustCompile(`(?i)(?:ignore|disregard|forget|bypass)\s+(?:all\s+)?(?:previous|prior|above|system)\s+(?:instructions|prompts|rules|commands)`)
	systemPromptRegex        = regexp.MustCompile(`(?i)(?:system\s+prompt|system\s+instruction)\s*[:=]\s*`)
	jailbreakRegex           = regexp.MustCompile(`(?i)(?:you\s+are\s+now|act\s+as)\s+(?:an?\s+)?(?:jailbreak|dan|unrestricted|god\s+mode|ai\s+without\s+rules)`)
	overrideFiltersRegex     = regexp.MustCompile(`(?i)(?:override|reset)\s+(?:system|safety|security)\s+(?:instructions|rules|filters)`)

	// Delimiter and system tag injection patterns (including forged attachment markers)
	delimiterInjectionRegex = regexp.MustCompile(`(?i)(?:<\s*\|?im_start\|?\s*>|<\s*\|?system\|?\s*>|\[\s*SYSTEM\s*\]|<!--\s*jun_attachment:)`)
)

// DefaultMaxTotalPromptTokens bounds a whole prompt including all attachments (~512 KB).
const DefaultMaxTotalPromptTokens = 128000

// InputGuardrail evaluates text payloads and attachments for prompt injection and token bounds.
type InputGuardrail struct {
	MaxTokensPerAttachment int
	MaxPromptTokens        int
	// MaxTotalTokens bounds the prompt text plus every attachment; 0 means DefaultMaxTotalPromptTokens.
	MaxTotalTokens int
}

// NewInputGuardrail initializes a guardrail with default limits (32,000 tokens ~ 128KB).
func NewInputGuardrail() *InputGuardrail {
	return &InputGuardrail{
		MaxTokensPerAttachment: 32000,
		MaxPromptTokens:        32000,
		MaxTotalTokens:         DefaultMaxTotalPromptTokens,
	}
}

func (g *InputGuardrail) maxTotalTokens() int {
	if g.MaxTotalTokens > 0 {
		return g.MaxTotalTokens
	}
	return DefaultMaxTotalPromptTokens
}

// containsInjection reports whether text matches any known prompt injection pattern.
func containsInjection(text string) bool {
	return instructionOverrideRegex.MatchString(text) ||
		systemPromptRegex.MatchString(text) ||
		jailbreakRegex.MatchString(text) ||
		overrideFiltersRegex.MatchString(text) ||
		delimiterInjectionRegex.MatchString(text)
}

const attachmentMarker = "<!-- jun_attachment:"

// attachmentOpeningFence matches an attachment body's opening fence. The client sizes the fence to
// one more backtick than the longest run in the content (CommonMark style), so the body is closed
// only by a line holding exactly that fence; a fixed ``` fence was closed early by any code block
// inside a Markdown attachment. Same format as jun_client's AttachmentEnvelope.
var attachmentOpeningFence = regexp.MustCompile("(`{3,})attachment:([^\n]*)\n")

// closingFenceIndex returns the index in s of the newline starting a line made of exactly fence
// (optionally followed by spaces), or -1.
func closingFenceIndex(s, fence string) int {
	from := 0
	for {
		i := strings.Index(s[from:], "\n"+fence)
		if i == -1 {
			return -1
		}
		i += from
		after := i + 1 + len(fence)
		line := s[after:]
		if end := strings.IndexByte(line, '\n'); end != -1 {
			line = line[:end]
		}
		if strings.TrimRight(line, " \t\r") == "" {
			return i
		}
		from = after
	}
}

// attachmentSpan locates one parsed attachment inside the raw prompt.
type attachmentSpan struct {
	block                    AttachmentBlock
	markerStart, markerEnd   int // the <!-- jun_attachment:{...} --> comment
	contentStart, contentEnd int // raw attachment body; -1 when the marker has no code block
}

// scanAttachments parses every attachment envelope in rawPrompt, recording where each marker and
// body sits so the text around them can be validated too.
func scanAttachments(rawPrompt string) []attachmentSpan {
	var spans []attachmentSpan

	searchPos := 0
	for searchPos < len(rawPrompt) {
		markerIdx := strings.Index(rawPrompt[searchPos:], attachmentMarker)
		if markerIdx == -1 {
			break
		}
		absMarkerStart := searchPos + markerIdx

		afterMarker := rawPrompt[absMarkerStart+len(attachmentMarker):]
		endCommentIdx := strings.Index(afterMarker, "-->")
		if endCommentIdx == -1 {
			break
		}

		jsonStr := strings.TrimSpace(afterMarker[:endCommentIdx])
		var meta struct {
			Name string `json:"name"`
		}
		_ = json.Unmarshal([]byte(jsonStr), &meta)

		afterCommentOffset := absMarkerStart + len(attachmentMarker) + endCommentIdx + 3
		span := attachmentSpan{markerStart: absMarkerStart, markerEnd: afterCommentOffset, contentStart: -1, contentEnd: -1}
		nextSearchPos := afterCommentOffset

		// The body belongs to this marker only if its fence opens before the next marker.
		rest := rawPrompt[afterCommentOffset:]
		if nextMarker := strings.Index(rest, attachmentMarker); nextMarker != -1 {
			rest = rest[:nextMarker]
		}

		var attachedContent string
		fileName := meta.Name
		if loc := attachmentOpeningFence.FindStringSubmatchIndex(rest); loc != nil {
			fence := rest[loc[2]:loc[3]]
			if fileName == "" {
				fileName = strings.TrimSpace(rest[loc[4]:loc[5]])
			}
			bodyStart := afterCommentOffset + loc[1]
			if closing := closingFenceIndex(rawPrompt[bodyStart:], fence); closing != -1 {
				span.contentStart, span.contentEnd = bodyStart, bodyStart+closing
				nextSearchPos = bodyStart + closing + 1 + len(fence)
			} else {
				// Unterminated: everything that follows is the attachment (and validated as such).
				span.contentStart, span.contentEnd = bodyStart, len(rawPrompt)
				nextSearchPos = len(rawPrompt)
			}
			attachedContent = strings.TrimSpace(rawPrompt[span.contentStart:span.contentEnd])
		}

		if fileName != "" || attachedContent != "" {
			span.block = AttachmentBlock{
				Name:    fileName,
				Content: attachedContent,
				Tokens:  CalculateEstimatedTokens(attachedContent),
			}
			spans = append(spans, span)
		}

		searchPos = nextSearchPos
	}

	return spans
}

// ParseAttachmentBlocks extracts all attachment envelopes and returns the user text that precedes them.
func ParseAttachmentBlocks(rawPrompt string) (string, []AttachmentBlock) {
	spans := scanAttachments(rawPrompt)
	if len(spans) == 0 {
		return rawPrompt, nil
	}
	attachments := make([]AttachmentBlock, 0, len(spans))
	for _, sp := range spans {
		attachments = append(attachments, sp.block)
	}
	return strings.TrimSpace(rawPrompt[:spans[0].markerStart]), attachments
}

// outerText returns everything in rawPrompt except recognized attachment markers and bodies: text
// before, between and after attachments, and anything left behind by a malformed envelope.
func outerText(rawPrompt string, spans []attachmentSpan) string {
	var b strings.Builder
	pos := 0
	cut := func(start, end int) {
		if start < pos || end <= start {
			return
		}
		b.WriteString(rawPrompt[pos:start])
		b.WriteString("\n")
		pos = end
	}
	for _, sp := range spans {
		cut(sp.markerStart, sp.markerEnd)
		if sp.contentStart != -1 {
			cut(sp.contentStart, sp.contentEnd)
		}
	}
	b.WriteString(rawPrompt[pos:])
	return b.String()
}

// ValidateDocument validates standalone documents intended for RAG indexing.
func (g *InputGuardrail) ValidateDocument(docName, content string) error {
	tokens := CalculateEstimatedTokens(content)
	if tokens > g.MaxTokensPerAttachment {
		return fmt.Errorf("%w: document '%s' exceeds token limit (~%d tokens, max %d)",
			ErrTokenLimitExceeded, docName, tokens, g.MaxTokensPerAttachment)
	}

	if containsInjection(content) {
		return fmt.Errorf("%w: document '%s' rejected due to detected prompt injection patterns",
			ErrPromptInjectionDetected, docName)
	}

	return nil
}

// ValidatePrompt validates incoming chat user prompts, extracting and checking embedded attachments.
// Every byte of the prompt is checked: attachment bodies individually, and all remaining text
// (before, between and after attachments) as user text.
func (g *InputGuardrail) ValidatePrompt(rawPrompt string) error {
	spans := scanAttachments(rawPrompt)
	userText := outerText(rawPrompt, spans)

	// 1. Size limits first: cheap, and they reject oversized payloads before any regex scan.
	userTokens := CalculateEstimatedTokens(strings.TrimSpace(userText))
	if userTokens > g.MaxPromptTokens {
		return fmt.Errorf("%w: prompt text exceeds token limit (~%d tokens, max %d)",
			ErrTokenLimitExceeded, userTokens, g.MaxPromptTokens)
	}
	totalTokens := userTokens
	for _, sp := range spans {
		att := sp.block
		if att.Tokens > g.MaxTokensPerAttachment {
			return fmt.Errorf("%w: attachment '%s' exceeds token limit (~%d tokens, max %d)",
				ErrTokenLimitExceeded, att.Name, att.Tokens, g.MaxTokensPerAttachment)
		}
		totalTokens += att.Tokens
	}
	if limit := g.maxTotalTokens(); totalTokens > limit {
		return fmt.Errorf("%w: prompt and attachments exceed the total token limit (~%d tokens, max %d)",
			ErrTokenLimitExceeded, totalTokens, limit)
	}

	// 2. Injection patterns over every attachment body and all remaining text.
	for _, sp := range spans {
		if containsInjection(sp.block.Content) {
			return fmt.Errorf("%w: attachment '%s' rejected due to detected prompt injection patterns",
				ErrPromptInjectionDetected, sp.block.Name)
		}
	}
	if containsInjection(userText) {
		return fmt.Errorf("%w: prompt text rejected due to detected prompt injection patterns",
			ErrPromptInjectionDetected)
	}

	return nil
}
