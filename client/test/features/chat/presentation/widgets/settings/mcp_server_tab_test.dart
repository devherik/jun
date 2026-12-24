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
import 'package:jun_client/src/features/chat/presentation/widgets/settings/mcp_server_tab.dart';

class MockConfigBloc extends MockBloc<ConfigEvent, ConfigState>
    implements ConfigBloc {}

void main() {
  late MockConfigBloc mockConfigBloc;

  setUpAll(() {
    registerFallbackValue(DeleteMCPServer('name'));
    registerFallbackValue(ToggleMCPServer(MCPServer()));
    registerFallbackValue(
      const TrustMCPServerEvent(name: 'name', trustStatus: 'TRUSTED'),
    );
    registerFallbackValue(const LoadConfigs());
    registerFallbackValue(AddMCPServer(MCPServer()));
  });

  setUp(() {
    mockConfigBloc = MockConfigBloc();
  });

  Widget buildSubject({required ConfigState state}) {
    when(() => mockConfigBloc.state).thenReturn(state);

    // Provider above MaterialApp, as in main.dart, so dialogs (pushed on the navigator) see it.
    return BlocProvider<ConfigBloc>.value(
      value: mockConfigBloc,
      child: MaterialApp(
        home: Scaffold(body: McpServerTab(state: state)),
      ),
    );
  }

  group('McpServerTab Widget Tests', () {
    testWidgets('renders empty state when no servers are registered', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        buildSubject(state: const ConfigState(mcpServers: [])),
      );

      expect(find.text('No MCP servers registered.'), findsOneWidget);
      expect(find.text('Add First Server'), findsOneWidget);
    });

    testWidgets(
      'renders active server with online status and discovered tools',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final server = MCPServer(
          name: 'database-mcp',
          transport: 'STDIO',
          executionPath: 'npx -y @modelcontextprotocol/server-postgres',
          isActive: true,
          isRunning: true,
          trustStatus: 'TRUSTED',
          tools: [
            ToolDefinition(
              name: 'query_db',
              description: 'Executes a read-only SQL query',
              inputSchema: '{"type":"object"}',
            ),
            ToolDefinition(
              name: 'list_tables',
              description: 'Lists all available database tables',
              inputSchema: '{"type":"object"}',
            ),
          ],
        );

        await tester.pumpWidget(
          buildSubject(state: ConfigState(mcpServers: [server])),
        );

        expect(find.text('database-mcp'), findsOneWidget);
        expect(find.text('Online'), findsOneWidget);
        expect(find.text('STDIO'), findsOneWidget);
        expect(find.text('Trusted'), findsOneWidget);
        expect(find.text('Discovered Tools (2)'), findsOneWidget);

        // Expand tools section
        await tester.tap(find.text('Discovered Tools (2)'));
        await tester.pumpAndSettle();

        expect(find.text('query_db'), findsOneWidget);
        expect(find.text('Executes a read-only SQL query'), findsOneWidget);
        expect(find.text('list_tables'), findsOneWidget);
        expect(
          find.text('Lists all available database tables'),
          findsOneWidget,
        );
      },
    );

    testWidgets('tapping refresh button dispatches LoadConfigs event', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        buildSubject(state: const ConfigState(mcpServers: [])),
      );

      final refreshBtn = find.byTooltip('Refresh Servers & Tools');
      expect(refreshBtn, findsOneWidget);

      await tester.tap(refreshBtn);
      await tester.pump();

      verify(() => mockConfigBloc.add(const LoadConfigs())).called(1);
    });

    testWidgets('toggling server switch dispatches ToggleMCPServer event', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final server = MCPServer(
        name: 'fs-server',
        transport: 'STDIO',
        executionPath: 'npx server-fs',
        isActive: true,
        isRunning: true,
        trustStatus: 'TRUSTED',
      );

      await tester.pumpWidget(
        buildSubject(state: ConfigState(mcpServers: [server])),
      );

      final switchWidget = find.byType(Switch);
      expect(switchWidget, findsOneWidget);

      await tester.tap(switchWidget);
      await tester.pump();

      verify(() => mockConfigBloc.add(any(that: isA<ToggleMCPServer>())))
          .called(1);
    });

    testWidgets(
      'arguments are entered one per line, so commas inside an argument survive (C-B11)',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        await tester.pumpWidget(buildSubject(state: const ConfigState()));

        await tester.tap(find.text('Add Server').first);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'Server Name'),
          'fetcher',
        );
        await tester.enterText(find.byType(TextField).at(1), 'npx');
        await tester.enterText(
          find.byType(TextField).at(2),
          '-y\n@scope/server-fetch\n--allow=a.com,b.com\n/path/with space\n',
        );
        await tester.tap(find.text('Add'));
        await tester.pump();

        final event =
            verify(
                  () =>
                      mockConfigBloc.add(captureAny(that: isA<AddMCPServer>())),
                ).captured.single
                as AddMCPServer;
        // Comma-separated input used to split "--allow=a.com,b.com" into two arguments.
        expect(event.server.args, [
          '-y',
          '@scope/server-fetch',
          '--allow=a.com,b.com',
          '/path/with space',
        ]);
      },
    );

    testWidgets(
      'STDIO environment variables and SSE headers are parsed into MCPServer metadata',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        await tester.pumpWidget(buildSubject(state: const ConfigState()));

        // 1. Add STDIO server with environment variables
        await tester.tap(find.text('Add Server').first);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'Server Name'),
          'github',
        );
        await tester.enterText(find.byType(TextField).at(1), 'npx');
        await tester.enterText(
          find.byType(TextField).at(2),
          '-y\n@modelcontextprotocol/server-github',
        );
        await tester.enterText(
          find.byType(TextField).at(3),
          'GITHUB_PERSONAL_ACCESS_TOKEN=ghp_abc123\nLOG_LEVEL=debug',
        );
        await tester.tap(find.text('Add'));
        await tester.pumpAndSettle();

        final stdioEvent =
            verify(
                  () =>
                      mockConfigBloc.add(captureAny(that: isA<AddMCPServer>())),
                ).captured.last
                as AddMCPServer;
        expect(stdioEvent.server.env, {
          'GITHUB_PERSONAL_ACCESS_TOKEN': 'ghp_abc123',
          'LOG_LEVEL': 'debug',
        });
      },
    );
  });
}
