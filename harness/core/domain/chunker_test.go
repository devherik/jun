// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package domain_test

import (
	"reflect"
	"strings"
	"testing"

	"github.com/devherik/jun/harness/core/domain"
)

func TestSplitParagraphs(t *testing.T) {
	tests := []struct {
		name     string
		input    string
		expected []string
	}{
		{
			name:     "empty input",
			input:    "",
			expected: nil,
		},
		{
			name:     "single paragraph without newline",
			input:    "Hello world",
			expected: []string{"Hello world"},
		},
		{
			name:     "multiple paragraphs with newlines and carriage returns",
			input:    "Paragraph 1\r\n\nParagraph 2\n\nParagraph 3",
			expected: []string{"Paragraph 1", "Paragraph 2", "Paragraph 3"},
		},
		{
			name:     "preserves internal line breaks within single paragraph",
			input:    "Line 1\nLine 2\nLine 3",
			expected: []string{"Line 1\nLine 2\nLine 3"},
		},
		{
			name:     "handles whitespace-only lines between paragraphs",
			input:    "Paragraph 1\n   \nParagraph 2",
			expected: []string{"Paragraph 1", "Paragraph 2"},
		},
		{
			name:     "handles trailing and leading blank lines",
			input:    "\n\nParagraph 1\n\n",
			expected: []string{"Paragraph 1"},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			result := domain.SplitParagraphs(tt.input)
			if !reflect.DeepEqual(result, tt.expected) {
				t.Errorf("expected %v, got %v", tt.expected, result)
			}
		})
	}
}

func TestChunkText(t *testing.T) {
	tests := []struct {
		name      string
		input     string
		chunkSize int
		expected  []string
	}{
		{
			name:      "empty input",
			input:     "",
			chunkSize: 50,
			expected:  nil,
		},
		{
			name:      "short paragraphs below chunk size",
			input:     "Short paragraph 1\n\nShort paragraph 2",
			chunkSize: 50,
			expected:  []string{"Short paragraph 1", "Short paragraph 2"},
		},
		{
			name:      "long paragraph split into chunks",
			input:     strings.Repeat("a", 105),
			chunkSize: 50,
			expected:  []string{strings.Repeat("a", 50), strings.Repeat("a", 50), strings.Repeat("a", 5)},
		},
		{
			name:      "handles unicode runes properly",
			input:     "Olá mundo! Esta é uma frase de teste com acentuação.",
			chunkSize: 20,
			expected: []string{
				string([]rune("Olá mundo! Esta é um")),
				string([]rune("a frase de teste com")),
				string([]rune(" acentuação.")),
			},
		},
		{
			name:      "handles structured line-delimited JSON records",
			input:     "{\"sheet\":\"Sales\",\"row\":2,\"Product\":\"Widget A\",\"Price\":10.5}\n{\"sheet\":\"Sales\",\"row\":3,\"Product\":\"Widget B\",\"Price\":20.0}",
			chunkSize: 100,
			expected: []string{
				"{\"sheet\":\"Sales\",\"row\":2,\"Product\":\"Widget A\",\"Price\":10.5}",
				"{\"sheet\":\"Sales\",\"row\":3,\"Product\":\"Widget B\",\"Price\":20.0}",
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			result := domain.ChunkText(tt.input, tt.chunkSize)
			if !reflect.DeepEqual(result, tt.expected) {
				t.Errorf("expected %v, got %v", tt.expected, result)
			}
		})
	}
}

func TestChunkTextWithOverlap(t *testing.T) {
	tests := []struct {
		name        string
		input       string
		chunkSize   int
		overlapSize int
		expected    []string
	}{
		{
			name:        "empty input",
			input:       "",
			chunkSize:   50,
			overlapSize: 10,
			expected:    nil,
		},
		{
			name:        "single paragraph below chunk size",
			input:       "Hello world",
			chunkSize:   50,
			overlapSize: 10,
			expected:    []string{"Hello world"},
		},
		{
			name:        "exact overlap progression",
			input:       "1234567890",
			chunkSize:   6,
			overlapSize: 2,
			expected:    []string{"123456", "567890"},
		},
		{
			name:        "overlap capped at chunkSize minus one",
			input:       "abcdefghij",
			chunkSize:   5,
			overlapSize: 10, // overlap >= chunkSize, capped to 4 (step = 1)
			expected:    []string{"abcde", "bcdef", "cdefg", "defgh", "efghi", "fghij"},
		},
		{
			name:        "negative overlap defaults to zero",
			input:       "1234567890",
			chunkSize:   5,
			overlapSize: -5,
			expected:    []string{"12345", "67890"},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			result := domain.ChunkTextWithOverlap(tt.input, tt.chunkSize, tt.overlapSize)
			if !reflect.DeepEqual(result, tt.expected) {
				t.Errorf("expected %v, got %v", tt.expected, result)
			}
		})
	}
}

func BenchmarkSplitParagraphs_128KB(b *testing.B) {
	// 128 KB payload: simulate markdown/text with paragraphs and lines
	line := "This is a typical line of text in a document that contains several words and sentences.\n"
	repeatCount := (128 * 1024) / len(line)
	data := strings.Repeat(line, repeatCount)

	b.ResetTimer()
	b.ReportAllocs()
	for i := 0; i < b.N; i++ {
		_ = domain.SplitParagraphs(data)
	}
}

func BenchmarkSplitParagraphs_GiantParagraph_128KB(b *testing.B) {
	data := strings.Repeat("a", 128*1024)
	b.ResetTimer()
	b.ReportAllocs()
	for i := 0; i < b.N; i++ {
		_ = domain.SplitParagraphs(data)
	}
}

func BenchmarkChunkText_128KB(b *testing.B) {
	line := "This is a typical line of text in a document that contains several words and sentences.\n"
	repeatCount := (128 * 1024) / len(line)
	data := strings.Repeat(line, repeatCount)

	b.ResetTimer()
	b.ReportAllocs()
	for i := 0; i < b.N; i++ {
		_ = domain.ChunkText(data, 500)
	}
}
