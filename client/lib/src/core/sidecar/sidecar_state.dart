// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';

@immutable
abstract class SidecarState {
  const SidecarState();
}

class SidecarInitial extends SidecarState {
  const SidecarInitial();
}

class SidecarChecking extends SidecarState {
  const SidecarChecking();
}

class SidecarStarting extends SidecarState {
  const SidecarStarting();
}

class SidecarConnected extends SidecarState {
  final String host;
  final int port;

  const SidecarConnected({this.host = '127.0.0.1', this.port = 50051});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SidecarConnected &&
          runtimeType == other.runtimeType &&
          host == other.host &&
          port == other.port;

  @override
  int get hashCode => host.hashCode ^ port.hashCode;
}

class SidecarDisconnected extends SidecarState {
  final String message;

  const SidecarDisconnected({this.message = 'Sidecar offline'});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SidecarDisconnected &&
          runtimeType == other.runtimeType &&
          message == other.message;

  @override
  int get hashCode => message.hashCode;
}

class SidecarError extends SidecarState {
  final String error;

  const SidecarError(this.error);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SidecarError &&
          runtimeType == other.runtimeType &&
          error == other.error;

  @override
  int get hashCode => error.hashCode;
}
