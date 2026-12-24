// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/src/core/sidecar/sidecar_bloc.dart';
import 'package:jun_client/src/core/sidecar/sidecar_event.dart';
import 'package:jun_client/src/core/sidecar/sidecar_process_manager.dart';
import 'package:jun_client/src/core/sidecar/sidecar_state.dart';

class MockSidecarProcessManager extends Mock implements SidecarProcessManager {}

void main() {
  group('SidecarBloc Tests', () {
    late MockSidecarProcessManager mockProcessManager;
    late StreamController<int> exits;
    late SidecarBloc sidecarBloc;

    setUp(() {
      mockProcessManager = MockSidecarProcessManager();
      exits = StreamController<int>.broadcast();
      when(() => mockProcessManager.host).thenReturn('127.0.0.1');
      when(() => mockProcessManager.port).thenReturn(50051);
      when(() => mockProcessManager.stopDaemon()).thenAnswer((_) async {});
      when(() => mockProcessManager.exits).thenAnswer((_) => exits.stream);
      sidecarBloc = SidecarBloc(processManager: mockProcessManager);
    });

    tearDown(() {
      sidecarBloc.close();
      exits.close();
    });

    test('initial state should be SidecarInitial', () {
      expect(sidecarBloc.state, isA<SidecarInitial>());
    });

    blocTest<SidecarBloc, SidecarState>(
      'emits [SidecarChecking, SidecarConnected] when isDaemonAlive returns true',
      build: () {
        when(() => mockProcessManager.isDaemonAlive())
            .thenAnswer((_) async => true);
        return sidecarBloc;
      },
      act: (bloc) => bloc.add(const CheckSidecarStatusEvent()),
      expect: () => [
        const SidecarChecking(),
        const SidecarConnected(host: '127.0.0.1', port: 50051),
      ],
    );

    blocTest<SidecarBloc, SidecarState>(
      'emits [SidecarChecking, SidecarDisconnected] when isDaemonAlive returns false',
      build: () {
        when(() => mockProcessManager.isDaemonAlive())
            .thenAnswer((_) async => false);
        return sidecarBloc;
      },
      act: (bloc) => bloc.add(const CheckSidecarStatusEvent()),
      expect: () => [
        const SidecarChecking(),
        const SidecarDisconnected(message: 'Sidecar offline'),
      ],
    );

    blocTest<SidecarBloc, SidecarState>(
      'emits [SidecarStarting, SidecarConnected] when startDaemon succeeds',
      build: () {
        when(() => mockProcessManager.startDaemon())
            .thenAnswer((_) async => true);
        return sidecarBloc;
      },
      act: (bloc) => bloc.add(const StartSidecarEvent()),
      expect: () => [
        const SidecarStarting(),
        const SidecarConnected(host: '127.0.0.1', port: 50051),
      ],
    );

    blocTest<SidecarBloc, SidecarState>(
      'emits [SidecarStarting, SidecarError] when startDaemon fails',
      build: () {
        when(() => mockProcessManager.startDaemon())
            .thenAnswer((_) async => false);
        return sidecarBloc;
      },
      act: (bloc) => bloc.add(const StartSidecarEvent()),
      expect: () => [
        const SidecarStarting(),
        const SidecarError('Failed to bootstrap sidecar daemon'),
      ],
    );

    group('noticing a daemon that died (C-B5)', () {
      blocTest<SidecarBloc, SidecarState>(
        'a spawned daemon exiting on its own surfaces as an error',
        build: () {
          when(() => mockProcessManager.startDaemon())
              .thenAnswer((_) async => true);
          return sidecarBloc;
        },
        act: (bloc) async {
          bloc.add(const StartSidecarEvent());
          await Future<void>.delayed(const Duration(milliseconds: 10));
          exits.add(2);
        },
        wait: const Duration(milliseconds: 30),
        expect: () => [
          const SidecarStarting(),
          const SidecarConnected(host: '127.0.0.1', port: 50051),
          const SidecarError('Sidecar daemon exited unexpectedly (code 2)'),
        ],
      );

      blocTest<SidecarBloc, SidecarState>(
        'a daemon that stops responding is reported by the periodic health check',
        build: () {
          var probes = 0;
          when(() => mockProcessManager.isDaemonAlive()).thenAnswer(
            (_) async => ++probes == 1, // alive on connect, then gone
          );
          return SidecarBloc(
            processManager: mockProcessManager,
            healthCheckInterval: const Duration(milliseconds: 20),
          );
        },
        act: (bloc) => bloc.add(const CheckSidecarStatusEvent()),
        wait: const Duration(milliseconds: 80),
        expect: () => [
          const SidecarChecking(),
          const SidecarConnected(host: '127.0.0.1', port: 50051),
          const SidecarDisconnected(message: 'Sidecar stopped responding'),
        ],
      );

      blocTest<SidecarBloc, SidecarState>(
        'a healthy daemon produces no extra states (no banner flicker)',
        build: () {
          when(() => mockProcessManager.isDaemonAlive())
              .thenAnswer((_) async => true);
          return SidecarBloc(
            processManager: mockProcessManager,
            healthCheckInterval: const Duration(milliseconds: 20),
          );
        },
        act: (bloc) => bloc.add(const CheckSidecarStatusEvent()),
        wait: const Duration(milliseconds: 100),
        expect: () => [
          const SidecarChecking(),
          const SidecarConnected(host: '127.0.0.1', port: 50051),
        ],
      );
    });

    blocTest<SidecarBloc, SidecarState>(
      'emits [SidecarDisconnected] when StopSidecarEvent is received',
      build: () {
        when(() => mockProcessManager.stopDaemon()).thenAnswer((_) async {});
        return sidecarBloc;
      },
      act: (bloc) => bloc.add(const StopSidecarEvent()),
      expect: () => [const SidecarDisconnected(message: 'Sidecar stopped')],
    );
  });
}
