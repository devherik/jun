// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/core/config/app_config.dart';
import 'package:jun_client/src/core/sidecar/sidecar_process_manager.dart';

void main() {
  // These spawn real child processes to exercise the actual OS signal behavior; skip on
  // platforms without POSIX signals/shells (Windows kill() always terminates immediately,
  // so there's nothing meaningful to exercise there).
  final skip = Platform.isWindows
      ? 'terminateProcess exercises POSIX signal escalation'
      : null;

  test(
    'terminateProcess returns promptly once the process exits on SIGTERM',
    () async {
      final process = await Process.start('sleep', ['30']);
      addTearDown(() => process.kill(ProcessSignal.sigkill));

      final stopwatch = Stopwatch()..start();
      await terminateProcess(process, timeout: const Duration(seconds: 5));
      stopwatch.stop();

      final exitCode = await process.exitCode;
      expect(exitCode, isNonZero); // killed by SIGTERM
      expect(
        stopwatch.elapsed,
        lessThan(const Duration(seconds: 2)),
        reason:
            'sleep responds to SIGTERM immediately; no need to wait out '
            'the full timeout or escalate to SIGKILL',
      );
    },
    skip: skip,
  );

  test(
    'terminateProcess escalates to SIGKILL when the process ignores SIGTERM',
    () async {
      // A daemon wedged inside a blocking syscall, or one that traps SIGTERM, would otherwise
      // hang stopDaemon() (and therefore the app-exit cleanup) indefinitely.
      final process = await Process.start('bash', [
        '-c',
        'trap "" TERM; sleep 30',
      ]);
      addTearDown(() => process.kill(ProcessSignal.sigkill));

      await terminateProcess(
        process,
        timeout: const Duration(milliseconds: 300),
      );

      final exitCode = await process.exitCode.timeout(
        const Duration(seconds: 2),
      );
      expect(exitCode, isNonZero); // only SIGKILL can have ended this
    },
    skip: skip,
  );

  group('startDaemon (C-B5)', () {
    late Directory dir;
    late File launchLog;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('jun_sidecar_test');
      launchLog = File('${dir.path}/launches.log');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('a retry while the first daemon is still booting does not spawn a second one', () async {
      final manager = SidecarProcessManager(
        config: AppConfig(devMode: true, port: await unusedPort()),
        daemonBinaryPath: await fakeDaemon(dir, launchLog),
      );
      addTearDown(manager.stopDaemon);

      // Times out (the fake never listens), which made the UI offer "Retry".
      expect(await manager.startDaemon(maxWaitSeconds: 1), isFalse);
      expect(await manager.startDaemon(maxWaitSeconds: 1), isFalse);

      expect(
        launchLog.readAsLinesSync(),
        hasLength(1),
        reason:
            'the retry must keep waiting for the process it already owns, '
            'not orphan it by spawning another',
      );
    }, skip: skip);

    test('reports the exit of a daemon it spawned', () async {
      final manager = SidecarProcessManager(
        config: AppConfig(devMode: true, port: await unusedPort()),
        daemonBinaryPath: await fakeDaemon(dir, launchLog, exitCode: 3),
      );
      final exits = <int>[];
      final sub = manager.exits.listen(exits.add);
      addTearDown(sub.cancel);

      expect(await manager.startDaemon(maxWaitSeconds: 1), isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(exits, [3]);
      // Once it is gone, a retry may (and should) launch again.
      expect(await manager.startDaemon(maxWaitSeconds: 1), isFalse);
      expect(launchLog.readAsLinesSync(), hasLength(2));
    }, skip: skip);
  });

  group('launch configuration (TD-10)', () {
    late Directory dir;
    late File launchLog;
    late String binary;

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('jun_sidecar_launch');
      launchLog = File('${dir.path}/launch.log');
      // Laid out like a checkout: <root>/bin/jun-daemon.
      Directory('${dir.path}/bin').createSync();
      binary = await recordingDaemon('${dir.path}/bin', launchLog);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    Map<String, String> launch() => {
      for (final line in launchLog.readAsLinesSync())
        line.substring(0, line.indexOf('=')): line.substring(
          line.indexOf('=') + 1,
        ),
    };

    test(
      'release: data in the configured directory, passed as absolute paths',
      () async {
        final dataDir = '${dir.path}/home/.jun';
        final port = await unusedPort();
        final manager = SidecarProcessManager(
          config: AppConfig(devMode: false, dataDir: dataDir, port: port),
          daemonBinaryPath: binary,
        );
        addTearDown(manager.stopDaemon);

        await manager.startDaemon(maxWaitSeconds: 1);

        final run = launch();
        expect(
          run['ARGS'],
          '-port $port -db $dataDir/jun.db -config $dataDir/config.json',
        );
        expect(run['CWD'], Directory(dataDir).resolveSymbolicLinksSync());
        expect(run['DEVELOPMENT'], 'false');
        expect(Directory(dataDir).existsSync(), isTrue);
        final mode = (await Process.run('stat', [
          '-c',
          '%a',
          dataDir,
        ])).stdout.toString().trim();
        expect(mode, '700', reason: 'the database holds encrypted API keys');
      },
      skip: skip,
    );

    test('dev: runs from the daemon checkout with -dev', () async {
      final port = await unusedPort();
      final manager = SidecarProcessManager(
        config: AppConfig(devMode: true, port: port),
        daemonBinaryPath: binary,
      );
      addTearDown(manager.stopDaemon);

      await manager.startDaemon(maxWaitSeconds: 1);

      final run = launch();
      expect(run['ARGS'], '-port $port -dev');
      expect(run['CWD'], dir.resolveSymbolicLinksSync());
      expect(run['DEVELOPMENT'], 'true');
    }, skip: skip);
  });

  test('release builds only look for the daemon next to the executable', () {
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final release = SidecarProcessManager(
      config: const AppConfig(devMode: false),
    ).daemonBinaryCandidates();
    expect(release, isNotEmpty);
    for (final candidate in release) {
      expect(
        candidate,
        startsWith(exeDir),
        reason:
            'a path relative to the working directory would run whatever '
            'jun-daemon sits where the app was launched from',
      );
    }

    final dev = SidecarProcessManager(config: const AppConfig(devMode: true))
        .daemonBinaryCandidates();
    expect(
      dev,
      contains('../jun-harness/bin/${SidecarProcessManager.daemonBinaryName}'),
    );
  });

  test('the daemon binary carries the extension the OS needs to run it', () {
    expect(
      SidecarProcessManager.daemonBinaryName,
      Platform.isWindows ? 'jun-daemon.exe' : 'jun-daemon',
    );
    final release = SidecarProcessManager(
      config: const AppConfig(devMode: false),
    ).daemonBinaryCandidates();
    expect(
      release.every((c) => c.endsWith(SidecarProcessManager.daemonBinaryName)),
      isTrue,
    );
  });
}

/// A fake daemon that records its arguments, working directory and DEVELOPMENT variable, then
/// never listens.
Future<String> recordingDaemon(String binDir, File launchLog) async {
  final script = File('$binDir/jun-daemon');
  await script.writeAsString(
    '#!/bin/sh\n'
    'echo "ARGS=\$*" >> ${launchLog.path}\n'
    'echo "CWD=\$(pwd -P)" >> ${launchLog.path}\n'
    'echo "DEVELOPMENT=\$DEVELOPMENT" >> ${launchLog.path}\n'
    'exec sleep 30\n',
  );
  await Process.run('chmod', ['+x', script.path]);
  return script.path;
}

/// A fake daemon script: records each launch in [launchLog], then either never listens on the
/// port (sleeps) or exits immediately with [exitCode].
Future<String> fakeDaemon(
  Directory dir,
  File launchLog, {
  int? exitCode,
}) async {
  final script = File('${dir.path}/fake-daemon.sh');
  final body = exitCode == null ? 'exec sleep 30' : 'exit $exitCode';
  await script.writeAsString(
    '#!/bin/sh\necho launched >> ${launchLog.path}\n$body\n',
  );
  await Process.run('chmod', ['+x', script.path]);
  return script.path;
}

Future<int> unusedPort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}
