// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/core/config/app_config.dart';

void main() {
  final sep = Platform.pathSeparator;

  test('the daemon is reached on IPv4 loopback, not "localhost"', () {
    // The daemon binds 127.0.0.1 only; "localhost" may resolve to ::1 first.
    const config = AppConfig(devMode: true);
    expect(config.host, '127.0.0.1');
    expect(config.port, 50051);
  });

  test('release builds keep their data in ~/.jun', () {
    final config = AppConfig.forMode(devMode: false, home: '/home/u');
    expect(config.devMode, isFalse);
    expect(config.dataDir, '/home/u$sep.jun');
    expect(config.databasePath, '/home/u$sep.jun${sep}jun.db');
    expect(config.configPath, '/home/u$sep.jun${sep}config.json');
  });

  test('dev builds leave data placement to the daemon checkout', () {
    final config = AppConfig.forMode(devMode: true, home: '/home/u');
    expect(config.devMode, isTrue);
    expect(config.dataDir, isNull);
    expect(config.databasePath, isNull);
    expect(config.configPath, isNull);
  });

  test('fromEnvironment derives dev mode from the build mode', () {
    // flutter test runs in debug mode, where kReleaseMode is false.
    expect(AppConfig.fromEnvironment().devMode, isTrue);
  });
}
