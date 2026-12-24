// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/sidecar/sidecar_bloc.dart';
import 'core/sidecar/sidecar_state.dart';
import 'features/chat/presentation/chat_bloc.dart';
import 'features/chat/presentation/chat_event.dart';
import 'features/chat/presentation/config_bloc.dart';
import 'features/chat/presentation/config_event.dart';
import 'features/chat/presentation/rag_bloc.dart';
import 'features/chat/presentation/rag_event.dart';

/// Loads every daemon-backed bloc's data each time the sidecar becomes connected.
///
/// The blocs used to load once, at the same instant the sidecar started booting: on a cold start
/// those calls failed with UNAVAILABLE and nothing retried them once the daemon was up, leaving no
/// sessions and no selected model. Reloading on every transition to [SidecarConnected] also
/// refreshes everything after the daemon is restarted.
class DaemonDataLoader extends StatelessWidget {
  final Widget child;

  const DaemonDataLoader({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocListener<SidecarBloc, SidecarState>(
      listenWhen: (previous, current) =>
          current is SidecarConnected && previous is! SidecarConnected,
      listener: (context, state) {
        context.read<ChatBloc>().add(const LoadSessions());
        context.read<ConfigBloc>().add(const LoadConfigs());
        context.read<RAGBloc>().add(const LoadDocumentsEvent());
      },
      child: child,
    );
  }
}
