// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:ui' show AppExitResponse;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/main.dart';
import 'package:jun_client/src/core/grpc/daemon_client.dart';
import 'package:jun_client/src/core/sidecar/sidecar_process_manager.dart';

/// Records whether [stopDaemon] was called (and awaited to completion) without touching a real
/// process, so tests can focus on the exit-handling wiring rather than process signals (covered
/// separately in sidecar_process_manager_test.dart).
class _RecordingSidecarProcessManager extends SidecarProcessManager {
  bool stopDaemonCalled = false;

  @override
  Future<void> stopDaemon({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    stopDaemonCalled = true;
  }
}

class _MockDaemonClient extends Mock implements DaemonClient {}

void main() {
  late _RecordingSidecarProcessManager sidecarManager;
  late _MockDaemonClient daemonClient;

  setUp(() {
    sidecarManager = _RecordingSidecarProcessManager();
    daemonClient = _MockDaemonClient();
    when(() => daemonClient.shutdown()).thenAnswer((_) async {});
  });

  test('handleAppExitRequested stops the daemon and shuts down the gRPC channel, and awaits both', () async {
    final response = await handleAppExitRequested(sidecarManager, daemonClient);

    expect(sidecarManager.stopDaemonCalled, isTrue);
    verify(() => daemonClient.shutdown()).called(1);
    expect(response, AppExitResponse.exit);
  });

  testWidgets(
    'wired as AppLifecycleListener.onExitRequested, it runs when the engine requests an app exit',
    (tester) async {
      // This is what main() does, and what closing the window triggers on desktop: without an
      // onExitRequested handler, the process is torn down before BlocProvider ever gets a chance
      // to dispose SidecarBloc, orphaning the daemon child process.
      final listener = AppLifecycleListener(
        onExitRequested: () =>
            handleAppExitRequested(sidecarManager, daemonClient),
      );
      addTearDown(listener.dispose);

      // testWidgets bodies run inside a FakeAsync zone, where a real Future.delayed (as used by
      // _RecordingSidecarProcessManager.stopDaemon, standing in for the real one) never resolves
      // unless the fake clock is pumped forward. runAsync escapes to the real async zone, which is
      // what actually matters here: proving the engine's exit request awaits real async cleanup.
      final response = await tester.runAsync(
        () => tester.binding.handleRequestAppExit(),
      );

      expect(sidecarManager.stopDaemonCalled, isTrue);
      verify(() => daemonClient.shutdown()).called(1);
      expect(response, AppExitResponse.exit);
    },
  );
}
