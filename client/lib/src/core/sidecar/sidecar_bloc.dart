// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'sidecar_event.dart';
import 'sidecar_process_manager.dart';
import 'sidecar_state.dart';

/// Orchestrates background Go daemon sidecar lifecycle and connectivity state.
class SidecarBloc extends Bloc<SidecarEvent, SidecarState> {
  final SidecarProcessManager processManager;

  /// How often a connected daemon is probed. A crash used to go unnoticed: the banner stayed
  /// "connected" while every call failed with UNAVAILABLE.
  final Duration healthCheckInterval;

  StreamSubscription<int>? _exitsSub;
  Timer? _healthTimer;

  SidecarBloc({
    required this.processManager,
    this.healthCheckInterval = const Duration(seconds: 5),
  }) : super(const SidecarInitial()) {
    on<CheckSidecarStatusEvent>(_onCheckSidecarStatus);
    on<StartSidecarEvent>(_onStartSidecar);
    on<StopSidecarEvent>(_onStopSidecar);
    on<SidecarExitedEvent>(_onSidecarExited);
    on<SidecarHealthCheckEvent>(_onHealthCheck);
    _exitsSub = processManager.exits.listen(
      (code) => add(SidecarExitedEvent(code)),
    );
  }

  void _emitConnected(Emitter<SidecarState> emit) {
    emit(
      SidecarConnected(host: processManager.host, port: processManager.port),
    );
    _healthTimer?.cancel();
    _healthTimer = Timer.periodic(
      healthCheckInterval,
      (_) => add(const SidecarHealthCheckEvent()),
    );
  }

  void _onSidecarExited(SidecarExitedEvent event, Emitter<SidecarState> emit) {
    _healthTimer?.cancel();
    emit(
      SidecarError(
        'Sidecar daemon exited unexpectedly (code ${event.exitCode})',
      ),
    );
  }

  Future<void> _onHealthCheck(
    SidecarHealthCheckEvent event,
    Emitter<SidecarState> emit,
  ) async {
    if (state is! SidecarConnected) return;
    // Silent while healthy: emitting SidecarChecking every few seconds would flicker the banner.
    if (await processManager.isDaemonAlive()) return;
    if (state is! SidecarConnected) return;
    _healthTimer?.cancel();
    emit(const SidecarDisconnected(message: 'Sidecar stopped responding'));
  }

  Future<void> _onCheckSidecarStatus(
    CheckSidecarStatusEvent event,
    Emitter<SidecarState> emit,
  ) async {
    emit(const SidecarChecking());
    final isAlive = await processManager.isDaemonAlive();
    if (isAlive) {
      _emitConnected(emit);
    } else {
      emit(const SidecarDisconnected(message: 'Sidecar offline'));
    }
  }

  Future<void> _onStartSidecar(
    StartSidecarEvent event,
    Emitter<SidecarState> emit,
  ) async {
    emit(const SidecarStarting());
    final success = await processManager.startDaemon();
    if (success) {
      _emitConnected(emit);
    } else {
      emit(const SidecarError('Failed to bootstrap sidecar daemon'));
    }
  }

  Future<void> _onStopSidecar(
    StopSidecarEvent event,
    Emitter<SidecarState> emit,
  ) async {
    _healthTimer?.cancel();
    await processManager.stopDaemon();
    emit(const SidecarDisconnected(message: 'Sidecar stopped'));
  }

  @override
  Future<void> close() async {
    _healthTimer?.cancel();
    await _exitsSub?.cancel();
    await processManager.stopDaemon();
    return super.close();
  }
}
