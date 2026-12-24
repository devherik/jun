// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import '../config/app_config.dart';

/// Supplies the per-boot bearer token the Go daemon writes to `~/.jun_daemon_token` (0600).
///
/// The daemon rejects every RPC without `authorization: Bearer <token>`, so only
/// processes able to read the owner-only token file can talk to it over loopback.
class DaemonAuthToken {
  DaemonAuthToken({String? tokenFilePath})
    : tokenFilePath = tokenFilePath ?? defaultPath();

  final String tokenFilePath;

  /// Mirrors Go's `os.UserHomeDir()` used by the daemon to place the token file.
  static String defaultPath() =>
      '${userHomeDir()}${Platform.pathSeparator}.jun_daemon_token';

  /// gRPC metadata provider. The file is re-read on every call because the daemon
  /// generates a new token on each boot (e.g. after a sidecar restart).
  Future<void> attach(Map<String, String> metadata, String uri) async {
    final file = File(tokenFilePath);
    if (!await file.exists()) return;
    final token = (await file.readAsString()).trim();
    if (token.isNotEmpty) {
      metadata['authorization'] = 'Bearer $token';
    }
  }
}
