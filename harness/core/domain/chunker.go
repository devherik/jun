// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain

import (
	"strings"
)

// cleanParagraph trims leading and trailing whitespace and strips carriage returns.
func cleanParagraph(s string) string {
	s = strings.TrimSpace(s)
	if strings.IndexByte(s, '\r') != -1 {
		s = strings.ReplaceAll(s, "\r", "")
	}
	return s
}

// SplitParagraphs separates input text into non-empty paragraphs by blank line boundaries in O(n) time.
// Consecutive newlines separated only by whitespace are treated as paragraph delimiters.
func SplitParagraphs(text string) []string {
	n := len(text)
	if n == 0 {
		return nil
	}

	var paragraphs []string
	start := -1
	lastContent := -1
	newlineCount := 0

	for i := range n {
		b := text[i]
		if b == '\n' {
			newlineCount++
			if newlineCount >= 2 && start != -1 && lastContent >= start {
				p := cleanParagraph(text[start : lastContent+1])
				if len(p) > 0 {
					paragraphs = append(paragraphs, p)
				}
				start = -1
				lastContent = -1
			}
		} else if b == ' ' || b == '\t' || b == '\r' {
			// Horizontal whitespace or CR between newlines preserves potential paragraph break.
			// Whitespace inside a line is preserved, but lastContent is not updated until non-space.
		} else {
			// Non-whitespace byte encountered
			if newlineCount >= 2 && start != -1 && lastContent >= start {
				p := cleanParagraph(text[start : lastContent+1])
				if len(p) > 0 {
					paragraphs = append(paragraphs, p)
				}
				start = -1
				lastContent = -1
			}
			newlineCount = 0
			if start == -1 {
				start = i
			}
			lastContent = i
		}
	}

	if start != -1 && lastContent >= start {
		p := cleanParagraph(text[start : lastContent+1])
		if len(p) > 0 {
			paragraphs = append(paragraphs, p)
		}
	}

	return paragraphs
}

// ChunkText splits raw text into paragraph-aware chunks, ensuring each chunk does not exceed chunkSize runes.
func ChunkText(text string, chunkSize int) []string {
	return ChunkTextWithOverlap(text, chunkSize, 0)
}

// ChunkTextWithOverlap splits text into chunks up to chunkSize runes with overlapSize sliding window in O(n) time.
func ChunkTextWithOverlap(text string, chunkSize int, overlapSize int) []string {
	if chunkSize <= 0 {
		chunkSize = 500
	}
	if overlapSize < 0 {
		overlapSize = 0
	}
	if overlapSize >= chunkSize {
		overlapSize = chunkSize - 1
	}

	step := chunkSize - overlapSize
	if step <= 0 {
		step = 1
	}

	paragraphs := SplitParagraphs(text)
	if len(paragraphs) == 0 {
		return nil
	}

	var chunks []string
	for _, p := range paragraphs {
		if len(p) == 0 {
			continue
		}

		runes := []rune(p)
		if len(runes) <= chunkSize {
			chunks = append(chunks, p)
			continue
		}

		// Oversized paragraph: if overlap == 0 and contains internal newlines (e.g. line-delimited records),
		// split by line boundaries first to keep records intact where possible.
		if overlapSize == 0 && strings.Contains(p, "\n") {
			lines := strings.Split(p, "\n")
			for _, line := range lines {
				line = strings.TrimSpace(line)
				if len(line) == 0 {
					continue
				}
				lineRunes := []rune(line)
				if len(lineRunes) <= chunkSize {
					chunks = append(chunks, line)
				} else {
					for i := 0; i < len(lineRunes); i += step {
						end := min(i+chunkSize, len(lineRunes))
						chunks = append(chunks, string(lineRunes[i:end]))
						if end == len(lineRunes) {
							break
						}
					}
				}
			}
			continue
		}

		// Standard rune chunking with step/overlap
		for i := 0; i < len(runes); i += step {
			end := min(i+chunkSize, len(runes))
			chunks = append(chunks, string(runes[i:end]))
			if end == len(runes) {
				break
			}
		}
	}

	return chunks
}
