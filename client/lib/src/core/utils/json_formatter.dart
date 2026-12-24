// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';

const _prettyEncoder = JsonEncoder.withIndent('  ');

/// Pretty-prints a JSON string with two-space indentation for display.
///
/// Text that is not valid JSON is returned unchanged; empty or blank input is shown as `{}`
/// (the daemon's representation of "no arguments").
String formatPrettyJson(String raw) {
  if (raw.trim().isEmpty) return '{}';
  try {
    return _prettyEncoder.convert(jsonDecode(raw));
  } on FormatException {
    return raw;
  }
}
