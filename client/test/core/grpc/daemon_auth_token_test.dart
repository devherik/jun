// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/core/grpc/daemon_auth_token.dart';

void main() {
  late Directory tempDir;
  late String tokenPath;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('jun_auth_token_test');
    tokenPath = '${tempDir.path}${Platform.pathSeparator}.jun_daemon_token';
  });

  tearDown(() {
    tempDir.deleteSync(recursive: true);
  });

  test('attaches bearer token read from the token file', () async {
    File(tokenPath).writeAsStringSync('abc123\n');
    final metadata = <String, String>{};

    await DaemonAuthToken(tokenFilePath: tokenPath).attach(metadata, '/test');

    expect(metadata['authorization'], 'Bearer abc123');
  });

  test('re-reads the file on every call to follow daemon restarts', () async {
    final auth = DaemonAuthToken(tokenFilePath: tokenPath);
    File(tokenPath).writeAsStringSync('first');
    final first = <String, String>{};
    await auth.attach(first, '/test');

    File(tokenPath).writeAsStringSync('second');
    final second = <String, String>{};
    await auth.attach(second, '/test');

    expect(first['authorization'], 'Bearer first');
    expect(second['authorization'], 'Bearer second');
  });

  test('adds no header when the token file is missing or empty', () async {
    final auth = DaemonAuthToken(tokenFilePath: tokenPath);
    final missing = <String, String>{};
    await auth.attach(missing, '/test');

    File(tokenPath).writeAsStringSync('  \n');
    final empty = <String, String>{};
    await auth.attach(empty, '/test');

    expect(missing.containsKey('authorization'), isFalse);
    expect(empty.containsKey('authorization'), isFalse);
  });

  test('default path points to .jun_daemon_token in the home directory', () {
    expect(DaemonAuthToken.defaultPath(), endsWith('.jun_daemon_token'));
  });
}
