// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter/foundation.dart';

/// Runtime settings shared by the sidecar launcher and the gRPC client, so the address the
/// daemon is started on and the address the client dials cannot drift apart.
@immutable
class AppConfig {
  const AppConfig({
    required this.devMode,
    this.dataDir,
    this.host = '127.0.0.1',
    this.port = 50051,
  });

  /// The configuration for this build: dev mode unless this is a release build.
  factory AppConfig.fromEnvironment() =>
      AppConfig.forMode(devMode: !kReleaseMode);

  /// Dev builds run the daemon from its checkout, sharing the database with `go run`; release
  /// builds keep their data in `~/.jun`, next to the daemon's token and master key files.
  factory AppConfig.forMode({required bool devMode, String? home}) => AppConfig(
    devMode: devMode,
    dataDir: devMode
        ? null
        : '${home ?? userHomeDir()}${Platform.pathSeparator}.jun',
  );

  /// Loopback address the daemon binds. Not "localhost": that may resolve to ::1 first, where
  /// the daemon does not listen.
  final String host;
  final int port;

  /// Starts the daemon with `-dev` (verbose logging) and lets the app find the binary in the
  /// daemon checkout next to this one.
  final bool devMode;

  /// Directory holding the daemon's database and config.json. Null leaves both to the daemon's
  /// defaults, relative to its working directory (the checkout, in dev mode).
  final String? dataDir;

  String? get databasePath => _inDataDir('jun.db');
  String? get configPath => _inDataDir('config.json');

  String? _inDataDir(String name) =>
      dataDir == null ? null : '$dataDir${Platform.pathSeparator}$name';
}

/// Mirrors Go's `os.UserHomeDir()`, which the daemon uses for its token and key files.
String userHomeDir() =>
    Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'] ?? '.';
