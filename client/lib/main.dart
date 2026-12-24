// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:ui' show AppExitResponse;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'src/app.dart';
import 'src/core/config/app_config.dart';
import 'src/daemon_data_loader.dart';
import 'src/core/grpc/daemon_client.dart';
import 'src/core/grpc/grpc_daemon_client.dart';
import 'src/core/sidecar/sidecar_bloc.dart';
import 'src/core/sidecar/sidecar_event.dart';
import 'src/core/sidecar/sidecar_process_manager.dart';
import 'src/features/chat/data/default_attachment_file_processor.dart';
import 'src/features/chat/data/file_prompt_repository.dart';
import 'src/features/chat/data/grpc_chat_repository.dart';
import 'src/features/chat/data/grpc_config_repository.dart';
import 'src/features/chat/presentation/attachment_cubit.dart';
import 'src/features/chat/presentation/chat_bloc.dart';
import 'src/features/chat/presentation/config_bloc.dart';
import 'src/features/chat/presentation/prompt_bloc.dart';
import 'src/features/chat/presentation/prompt_event.dart';
import 'src/features/chat/presentation/rag_bloc.dart';

void main() {
  // Ensure Flutter engine integrations are initialized.
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Sidecar Process Manager & Infrastructure. Both share one AppConfig, so the client
  // dials the address the daemon is started on.
  final appConfig = AppConfig.fromEnvironment();
  final sidecarManager = SidecarProcessManager(config: appConfig);
  final daemonClient = GrpcDaemonClient(config: appConfig);
  final chatRepository = GrpcChatRepository(daemonClient);
  final configRepository = GrpcConfigRepository(daemonClient);
  final promptRepository = FilePromptRepository();

  // Closing the window on desktop terminates the process without giving BlocProvider a chance to
  // dispose SidecarBloc (whose close() stops the daemon), so the jun-daemon child is orphaned.
  // AppLifecycleListener.onExitRequested lets us await that cleanup before the app actually exits.
  // The listener registers itself with WidgetsBinding.instance and is never disposed, since it
  // must stay alive for the whole process lifetime.
  AppLifecycleListener(
    onExitRequested: () => handleAppExitRequested(sidecarManager, daemonClient),
  );

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<SidecarBloc>(
          create: (context) =>
              SidecarBloc(processManager: sidecarManager)
                ..add(const StartSidecarEvent()),
        ),
        BlocProvider<ChatBloc>(
          create: (context) => ChatBloc(chatRepository: chatRepository),
        ),
        BlocProvider<RAGBloc>(
          create: (context) => RAGBloc(chatRepository: chatRepository),
        ),
        BlocProvider<ConfigBloc>(
          create: (context) => ConfigBloc(configRepository: configRepository),
        ),
        BlocProvider<PromptBloc>(
          create: (context) =>
              PromptBloc(promptRepository: promptRepository)
                ..add(const LoadPrompts()),
        ),
        // The composition root is the only place presentation meets the data-layer processor.
        BlocProvider<AttachmentCubit>(
          create: (context) =>
              AttachmentCubit(fileProcessor: DefaultAttachmentFileProcessor()),
        ),
      ],
      // Daemon-backed blocs load once the sidecar is connected, not while it is still booting.
      child: const DaemonDataLoader(child: JunApp()),
    ),
  );
}

/// Stops the sidecar daemon and shuts down the gRPC channel, in that order, awaiting both.
///
/// Extracted as a top-level function (rather than an inline closure) so it can be unit-tested:
/// wiring an [AppLifecycleListener] whose `onExitRequested` doesn't actually await its cleanup
/// would silently reintroduce the orphaned-daemon bug this exists to fix.
@visibleForTesting
Future<AppExitResponse> handleAppExitRequested(
  SidecarProcessManager sidecarManager,
  DaemonClient daemonClient,
) async {
  await sidecarManager.stopDaemon();
  await daemonClient.shutdown();
  return AppExitResponse.exit;
}
