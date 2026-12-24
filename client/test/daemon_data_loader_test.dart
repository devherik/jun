// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/src/core/sidecar/sidecar_bloc.dart';
import 'package:jun_client/src/core/sidecar/sidecar_event.dart';
import 'package:jun_client/src/core/sidecar/sidecar_state.dart';
import 'package:jun_client/src/daemon_data_loader.dart';
import 'package:jun_client/src/features/chat/presentation/chat_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/chat_event.dart';
import 'package:jun_client/src/features/chat/presentation/chat_state.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/features/chat/presentation/rag_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/rag_event.dart';
import 'package:jun_client/src/features/chat/presentation/rag_state.dart';

class MockSidecarBloc extends MockBloc<SidecarEvent, SidecarState>
    implements SidecarBloc {}

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

class MockConfigBloc extends MockBloc<ConfigEvent, ConfigState>
    implements ConfigBloc {}

class MockRAGBloc extends MockBloc<RAGEvent, RAGState> implements RAGBloc {}

void main() {
  setUpAll(() {
    registerFallbackValue(const LoadSessions());
    registerFallbackValue(const LoadConfigs());
    registerFallbackValue(const LoadDocumentsEvent());
  });

  testWidgets(
    'loads daemon-backed data only once the sidecar is connected, and again after a reconnect',
    (tester) async {
      final sidecar = MockSidecarBloc();
      final chat = MockChatBloc();
      final config = MockConfigBloc();
      final rag = MockRAGBloc();
      final sidecarStates = StreamController<SidecarState>();
      addTearDown(sidecarStates.close);
      whenListen(
        sidecar,
        sidecarStates.stream,
        initialState: const SidecarInitial(),
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<SidecarBloc>.value(value: sidecar),
            BlocProvider<ChatBloc>.value(value: chat),
            BlocProvider<ConfigBloc>.value(value: config),
            BlocProvider<RAGBloc>.value(value: rag),
          ],
          child: const DaemonDataLoader(child: SizedBox()),
        ),
      );

      Future<void> emit(SidecarState s) async {
        sidecarStates.add(s);
        await tester.pump();
      }

      void expectLoads(int times) {
        verify(() => chat.add(any(that: isA<LoadSessions>()))).called(times);
        verify(() => config.add(any(that: isA<LoadConfigs>()))).called(times);
        verify(() => rag.add(any(that: isA<LoadDocumentsEvent>())))
            .called(times);
      }

      // While booting, calls would fail with UNAVAILABLE: nothing must be loaded yet.
      await emit(const SidecarStarting());
      verifyNever(() => chat.add(any()));

      await emit(const SidecarConnected());
      expectLoads(1);

      // Staying connected does not reload.
      await emit(const SidecarConnected(port: 50051));
      verifyNever(() => chat.add(any()));

      // After the daemon goes away and comes back, everything is reloaded.
      await emit(
        const SidecarDisconnected(message: 'Sidecar stopped responding'),
      );
      await emit(const SidecarConnected());
      expectLoads(1);
    },
  );
}
