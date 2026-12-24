// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

/// Categories of safety and guardrail violations for attached files.
enum GuardrailViolationType {
  none,
  promptInjection,
  tokenLimitExceeded,

  /// Rejected on size alone, before the file is read or decoded.
  fileTooLarge,
}

/// Result returned from evaluating attachment guardrails.
@immutable
class AttachmentValidationResult {
  final bool isValid;
  final GuardrailViolationType violationType;
  final String? reason;
  final int estimatedTokens;

  const AttachmentValidationResult.valid({required this.estimatedTokens})
    : isValid = true,
      violationType = GuardrailViolationType.none,
      reason = null;

  const AttachmentValidationResult.invalid({
    required this.violationType,
    required this.reason,
    required this.estimatedTokens,
  }) : isValid = false;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AttachmentValidationResult &&
        other.isValid == isValid &&
        other.violationType == violationType &&
        other.reason == reason &&
        other.estimatedTokens == estimatedTokens;
  }

  @override
  int get hashCode =>
      Object.hash(isValid, violationType, reason, estimatedTokens);
}

/// Exception thrown when an attached file violates guardrails (prompt injection, token limit, etc.).
class AttachmentGuardrailException implements Exception {
  final String fileName;
  final GuardrailViolationType violationType;
  final String reason;
  final int estimatedTokens;

  const AttachmentGuardrailException({
    required this.fileName,
    required this.violationType,
    required this.reason,
    this.estimatedTokens = 0,
  });

  @override
  String toString() => 'AttachmentGuardrailException ($fileName): $reason';
}

/// Contract interface for attachment validation and safety guardrails.
abstract class AttachmentGuardrail {
  /// Validates the file name, content, and byte size against guardrail policies.
  AttachmentValidationResult validate({
    required String fileName,
    required String content,
    required int sizeBytes,
  });
}
