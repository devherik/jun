// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/settings/tools_sandbox_tab.dart';

class MockConfigBloc extends MockBloc<ConfigEvent, ConfigState>
    implements ConfigBloc {}

void main() {
  late MockConfigBloc mockConfigBloc;

  setUpAll(() {
    registerFallbackValue(UpdateSecuritySettingsEvent(SecuritySettings()));
    registerFallbackValue(const AddSafeCommandEvent('pattern'));
    registerFallbackValue(const DeleteSafeCommandEvent('id'));
  });

  setUp(() {
    mockConfigBloc = MockConfigBloc();
  });

  Widget buildSubject({required ConfigState state}) {
    when(() => mockConfigBloc.state).thenReturn(state);

    return MaterialApp(
      home: Scaffold(
        body: BlocProvider<ConfigBloc>.value(
          value: mockConfigBloc,
          child: ToolsSandboxTab(state: state),
        ),
      ),
    );
  }

  group('ToolsSandboxTab Widget Tests', () {
    final defaultSettings = SecuritySettings(
      sandboxMode: 'SANDBOXED',
      sandboxPath: '/home/user/workspace',
      allowFileTools: true,
      allowTerminalTool: true,
      requireTerminalHitl: true,
    );

    final safeCommands = [
      SafeCommand(id: 'c1', pattern: 'git status'),
      SafeCommand(id: 'c2', pattern: 'ls -la'),
    ];

    testWidgets(
      'renders all security sections, sandbox path, and safe commands',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final state = ConfigState(
          securitySettings: defaultSettings,
          safeCommands: safeCommands,
        );

        await tester.pumpWidget(buildSubject(state: state));
        await tester.pumpAndSettle();

        expect(find.text('Standard Tools & Sandbox'), findsOneWidget);
        expect(find.text('Filesystem Sandbox'), findsOneWidget);
        expect(find.text('Standard Built-in Tools'), findsOneWidget);
        expect(find.text('Terminal Security & HITL'), findsOneWidget);

        expect(find.text('/home/user/workspace'), findsOneWidget);
        expect(find.text('git status'), findsOneWidget);
        expect(find.text('ls -la'), findsOneWidget);
      },
    );

    testWidgets(
      'toggling to Free mode dispatches UpdateSecuritySettingsEvent',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final state = ConfigState(securitySettings: defaultSettings);

        await tester.pumpWidget(buildSubject(state: state));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Free (Unrestricted)'));
        await tester.pump();

        verify(
          () => mockConfigBloc.add(
            any(
              that: isA<UpdateSecuritySettingsEvent>().having(
                (e) => e.settings.sandboxMode,
                'sandboxMode',
                'FREE',
              ),
            ),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'toggling allowFileTools switch dispatches UpdateSecuritySettingsEvent',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final state = ConfigState(securitySettings: defaultSettings);

        await tester.pumpWidget(buildSubject(state: state));
        await tester.pumpAndSettle();

        final switchFinder = find.widgetWithText(
          SwitchListTile,
          'Local File Operations',
        );
        expect(switchFinder, findsOneWidget);

        await tester.tap(switchFinder);
        await tester.pump();

        verify(
          () => mockConfigBloc.add(
            any(
              that: isA<UpdateSecuritySettingsEvent>().having(
                (e) => e.settings.allowFileTools,
                'allowFileTools',
                false,
              ),
            ),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'toggling requireTerminalHitl switch dispatches UpdateSecuritySettingsEvent',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final state = ConfigState(securitySettings: defaultSettings);

        await tester.pumpWidget(buildSubject(state: state));
        await tester.pumpAndSettle();

        final switchFinder = find.widgetWithText(
          SwitchListTile,
          'Require Approval for Commands',
        );
        expect(switchFinder, findsOneWidget);

        await tester.tap(switchFinder);
        await tester.pump();

        verify(
          () => mockConfigBloc.add(
            any(
              that: isA<UpdateSecuritySettingsEvent>().having(
                (e) => e.settings.requireTerminalHitl,
                'requireTerminalHitl',
                false,
              ),
            ),
          ),
        ).called(1);
      },
    );

    testWidgets('submitting safe command adds AddSafeCommandEvent', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = ConfigState(
        securitySettings: defaultSettings,
        safeCommands: safeCommands,
      );

      await tester.pumpWidget(buildSubject(state: state));
      await tester.pumpAndSettle();

      final inputFinder = find.widgetWithText(TextField, 'e.g. git status');
      expect(inputFinder, findsOneWidget);

      await tester.enterText(inputFinder, 'npm run build');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
      await tester.pump();

      verify(
        () => mockConfigBloc.add(const AddSafeCommandEvent('npm run build')),
      ).called(1);
    });

    testWidgets(
      'tapping delete pattern icon dispatches DeleteSafeCommandEvent',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final state = ConfigState(
          securitySettings: defaultSettings,
          safeCommands: safeCommands,
        );

        await tester.pumpWidget(buildSubject(state: state));
        await tester.pumpAndSettle();

        final deleteButton = find.byTooltip('Delete pattern').first;
        await tester.tap(deleteButton);
        await tester.pump();

        verify(() => mockConfigBloc.add(const DeleteSafeCommandEvent('c1')))
            .called(1);
      },
    );
  });
}
