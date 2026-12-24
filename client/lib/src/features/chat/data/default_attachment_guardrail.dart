// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import '../domain/attachment_guardrail.dart';

/// Default implementation of [AttachmentGuardrail] protecting against prompt injection and context window exhaustion.
class DefaultAttachmentGuardrail implements AttachmentGuardrail {
  final int maxTokensPerFile;
  final List<RegExp> _injectionPatterns;

  DefaultAttachmentGuardrail({
    this.maxTokensPerFile = 32000,
    List<RegExp>? customInjectionPatterns,
  }) : _injectionPatterns =
           customInjectionPatterns ??
           [
             RegExp(
               r'(?:ignore|disregard|forget|bypass)\s+(?:all\s+)?(?:previous|prior|above|system)\s+(?:instructions|prompts|rules|commands)',
               caseSensitive: false,
             ),
             RegExp(
               r'(?:system\s+prompt|system\s+instruction)\s*[:=]\s*',
               caseSensitive: false,
             ),
             RegExp(
               r'(?:you\s+are\s+now|act\s+as)\s+(?:an?\s+)?(?:jailbreak|dan|unrestricted|god\s+mode|ai\s+without\s+rules)',
               caseSensitive: false,
             ),
             RegExp(
               r'(?:override|reset)\s+(?:system|safety|security)\s+(?:instructions|rules|filters)',
               caseSensitive: false,
             ),
             RegExp(
               r'(?:<\s*\|?im_start\|?\s*>|<\s*\|?system\|?\s*>|\[\s*SYSTEM\s*\]|<!--\s*jun_attachment:)',
               caseSensitive: false,
             ),
           ];

  @override
  AttachmentValidationResult validate({
    required String fileName,
    required String content,
    required int sizeBytes,
  }) {
    // 1. Calculate estimated tokens: raw_text / 4 (poorly calc heuristic)
    final estimatedTokens = (content.length / 4).ceil();

    // 2. File size / token limit check
    if (estimatedTokens > maxTokensPerFile) {
      return AttachmentValidationResult.invalid(
        violationType: GuardrailViolationType.tokenLimitExceeded,
        reason:
            "File '$fileName' exceeds token limit: ~$estimatedTokens tokens (maximum allowed: $maxTokensPerFile)",
        estimatedTokens: estimatedTokens,
      );
    }

    // 3. Prompt injection regex check
    for (final pattern in _injectionPatterns) {
      if (pattern.hasMatch(content)) {
        return AttachmentValidationResult.invalid(
          violationType: GuardrailViolationType.promptInjection,
          reason:
              "File '$fileName' rejected: potential prompt injection pattern detected.",
          estimatedTokens: estimatedTokens,
        );
      }
    }

    return AttachmentValidationResult.valid(estimatedTokens: estimatedTokens);
  }
}
