// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

@immutable
abstract class SidecarEvent {
  const SidecarEvent();
}

/// Checks whether the sidecar daemon is responding on loopback.
class CheckSidecarStatusEvent extends SidecarEvent {
  const CheckSidecarStatusEvent();
}

/// Dispatched to spawn and bootstrap the sidecar daemon (how is up to the manager's AppConfig).
class StartSidecarEvent extends SidecarEvent {
  const StartSidecarEvent();
}

/// Dispatched on application exit to terminate child sidecar process.
class StopSidecarEvent extends SidecarEvent {
  const StopSidecarEvent();
}

/// Dispatched internally when a daemon this app spawned exits on its own (crash, fatal boot error).
class SidecarExitedEvent extends SidecarEvent {
  final int exitCode;

  const SidecarExitedEvent(this.exitCode);
}

/// Dispatched internally on a timer while connected, to notice a daemon that stopped responding
/// (including one the app reused rather than spawned, whose exit it cannot observe).
class SidecarHealthCheckEvent extends SidecarEvent {
  const SidecarHealthCheckEvent();
}
