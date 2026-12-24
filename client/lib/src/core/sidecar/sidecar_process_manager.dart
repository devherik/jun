// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// Manages native Go daemon sidecar lifecycle, health-checking, auto-bootstrapping, and graceful teardown.
class SidecarProcessManager {
  final AppConfig config;

  /// Overrides [resolveDaemonBinaryPath] (tests point it at a fake daemon).
  @visibleForTesting
  final String? daemonBinaryPath;

  Process? _process;
  Process? _stoppingProcess;
  StreamSubscription<String>? _stdoutSub;
  StreamSubscription<String>? _stderrSub;
  final StreamController<int> _exits = StreamController<int>.broadcast();

  SidecarProcessManager({AppConfig? config, this.daemonBinaryPath})
    : config = config ?? AppConfig.fromEnvironment();

  String get host => config.host;
  int get port => config.port;

  /// Exit codes of daemons this manager spawned that exited on their own (crash, fatal boot
  /// error). Exits caused by [stopDaemon] are not reported.
  Stream<int> get exits => _exits.stream;

  /// Tests whether the gRPC sidecar daemon is accepting TCP socket connections.
  Future<bool> isDaemonAlive({
    Duration timeout = const Duration(milliseconds: 800),
  }) async {
    try {
      final socket = await Socket.connect(host, port, timeout: timeout);
      await socket.close();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Where to look for the `jun-daemon` binary, in order.
  ///
  /// Release builds only look next to the executable: a path relative to the working directory
  /// would run whatever `jun-daemon` sits wherever the app happens to be launched from.
  @visibleForTesting
  List<String> daemonBinaryCandidates() {
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final name = daemonBinaryName;
    return [
      if (config.devMode) ...[
        // The daemon checkout next to this one, from `flutter run` in jun_client.
        '../jun-harness/bin/$name',
        '../../jun-harness/bin/$name',
        'jun-harness/bin/$name',
      ],
      '$exeDir/$name',
      '$exeDir/data/flutter_assets/bin/$name',
    ];
  }

  /// File name of the compiled daemon; Windows only runs files that carry an `.exe` extension.
  @visibleForTesting
  static String get daemonBinaryName =>
      Platform.isWindows ? 'jun-daemon.exe' : 'jun-daemon';

  /// Locates the compiled native `jun-daemon` binary.
  String? resolveDaemonBinaryPath() {
    for (final candidate in daemonBinaryCandidates()) {
      final file = File(candidate);
      if (file.existsSync()) {
        return file.absolute.path;
      }
    }
    return null;
  }

  /// Starts the sidecar daemon process if not already running.
  ///
  /// [maxWaitSeconds] covers the daemon's boot, whose initial configuration sync alone may take up
  /// to 15 s. A call made while a daemon this manager spawned is still booting (e.g. the UI's Retry
  /// after a timeout) waits for that process instead of spawning a second, orphaned one.
  Future<bool> startDaemon({int maxWaitSeconds = 20}) async {
    // 1. If already alive, reuse running daemon instance
    if (await isDaemonAlive()) {
      debugPrint(
        '[SidecarManager] Sidecar daemon already alive on $host:$port',
      );
      return true;
    }

    if (_process != null) {
      debugPrint('[SidecarManager] Daemon still booting; waiting for it.');
      return _waitUntilAlive(maxWaitSeconds);
    }

    // 2. Locate binary
    final binaryPath = daemonBinaryPath ?? resolveDaemonBinaryPath();
    if (binaryPath == null) {
      debugPrint('[SidecarManager] Could not locate jun-daemon binary.');
      return false;
    }

    final devMode = config.devMode;
    final dataDir = config.dataDir;

    try {
      // Without a data directory the daemon uses its defaults relative to its working
      // directory: the checkout root (<root>/bin/jun-daemon), as with `go run ./cmd/daemon`.
      final workingDir = dataDir ?? File(binaryPath).parent.parent.path;
      if (dataDir != null) await _prepareDataDir(dataDir);

      debugPrint(
        '[SidecarManager] Launching sidecar from: $binaryPath (Cwd: $workingDir)',
      );
      await _stdoutSub?.cancel();
      await _stderrSub?.cancel();
      final process = await Process.start(
        binaryPath,
        [
          '-port',
          port.toString(),
          if (config.databasePath case final db?) ...['-db', db],
          if (config.configPath case final cfg?) ...['-config', cfg],
          if (devMode) '-dev',
        ],
        workingDirectory: workingDir,
        environment: {'DEVELOPMENT': devMode ? 'true' : 'false'},
      );
      _process = process;

      _stdoutSub = process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
            debugPrint('[Daemon stdout] $line');
          });

      _stderrSub = process.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
            debugPrint('[Daemon stderr] $line');
          });

      // Capture this process: a callback for an older one must not clear the reference to a
      // newer daemon, which would let the next retry spawn yet another.
      process.exitCode.then((code) {
        debugPrint('[SidecarManager] Daemon process exited with code $code');
        if (identical(_process, process)) {
          _process = null;
        }
        if (!identical(_stoppingProcess, process) && !_exits.isClosed) {
          _exits.add(code);
        }
      });

      // 3. Poll for readiness
      return await _waitUntilAlive(maxWaitSeconds);
    } catch (e) {
      debugPrint('[SidecarManager] Error spawning daemon process: $e');
      return false;
    }
  }

  /// Creates the data directory, readable only by the user: the database holds the encrypted
  /// API keys and the conversations.
  Future<void> _prepareDataDir(String dataDir) async {
    await Directory(dataDir).create(recursive: true);
    if (!Platform.isWindows) {
      final result = await Process.run('chmod', ['700', dataDir]);
      if (result.exitCode != 0) {
        throw FileSystemException(
          'chmod 700 failed: ${result.stderr}',
          dataDir,
        );
      }
    }
  }

  Future<bool> _waitUntilAlive(int maxWaitSeconds) async {
    final stopwatch = Stopwatch()..start();
    while (stopwatch.elapsed < Duration(seconds: maxWaitSeconds)) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (_process == null) {
        debugPrint('[SidecarManager] Daemon exited while booting.');
        return false;
      }
      if (await isDaemonAlive()) {
        debugPrint(
          '[SidecarManager] Sidecar daemon successfully bootstrapped on $host:$port',
        );
        return true;
      }
    }

    debugPrint(
      '[SidecarManager] Timed out waiting for daemon to become alive.',
    );
    return false;
  }

  /// Gracefully terminates the running child process.
  ///
  /// Waits (bounded) for the process to actually exit after SIGTERM, so the daemon's own
  /// graceful shutdown (closing the gRPC listener, stopping MCP children, closing the database)
  /// has a chance to run before this returns, escalating to SIGKILL if it doesn't in time.
  Future<void> stopDaemon({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    await _stdoutSub?.cancel();
    await _stderrSub?.cancel();

    final process = _process;
    if (process == null) return;

    debugPrint('[SidecarManager] Terminating child sidecar process...');
    _stoppingProcess = process; // an exit we caused is not a crash
    await terminateProcess(process, timeout: timeout);

    // Only clear our own reference: startDaemon's exitCode callback may have already done so
    // (or, if a new daemon was started concurrently, may do so for that other process instead).
    if (identical(_process, process)) {
      _process = null;
    }
  }
}

/// Sends [ProcessSignal.sigterm] to [process] and waits up to [timeout] for it to exit,
/// escalating to [ProcessSignal.sigkill] if it hasn't (e.g. the process ignores SIGTERM).
///
/// Exposed at the library level (rather than private to [SidecarProcessManager]) so it can be
/// exercised directly against a real child process in tests, without needing to drive it through
/// [SidecarProcessManager.startDaemon]'s binary-path resolution.
@visibleForTesting
Future<void> terminateProcess(
  Process process, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  process.kill(ProcessSignal.sigterm);
  try {
    await process.exitCode.timeout(timeout);
  } on TimeoutException {
    debugPrint(
      '[SidecarManager] Process ${process.pid} did not exit within $timeout of SIGTERM; sending SIGKILL.',
    );
    process.kill(ProcessSignal.sigkill);
    await process.exitCode;
  }
}
