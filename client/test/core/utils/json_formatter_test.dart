// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/core/utils/json_formatter.dart';

void main() {
  group('formatPrettyJson', () {
    test('indents a JSON object with two spaces', () {
      expect(
        formatPrettyJson('{"query":"flutter","limit":5}'),
        '{\n  "query": "flutter",\n  "limit": 5\n}',
      );
    });

    test('indents nested JSON arrays', () {
      expect(formatPrettyJson('[1,[2]]'), '[\n  1,\n  [\n    2\n  ]\n]');
    });

    test('returns non-JSON text unchanged', () {
      expect(formatPrettyJson('Not a json'), 'Not a json');
    });

    test('shows empty or blank input as an empty object', () {
      expect(formatPrettyJson(''), '{}');
      expect(formatPrettyJson('   '), '{}');
    });
  });
}
