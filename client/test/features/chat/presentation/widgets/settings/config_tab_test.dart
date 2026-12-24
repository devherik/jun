// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jun_client/src/features/chat/domain/entities/entities.dart';
import 'package:jun_client/src/features/chat/presentation/config_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/config_event.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/settings/config_tab.dart';

class MockConfigBloc extends MockBloc<ConfigEvent, ConfigState>
    implements ConfigBloc {}

ConfigState stateWith(String apiKey, {List<LLMModel> models = const []}) =>
    ConfigState(
      providers: [
        LLMProviderConfig(
          id: 'p1',
          provider: 'GEMINI',
          apiKey: apiKey,
          isActive: true,
        ),
      ],
      models: models,
    );

void main() {
  late MockConfigBloc bloc;

  setUp(() {
    bloc = MockConfigBloc();
    when(() => bloc.state).thenReturn(stateWith('••••••••abcd'));
  });

  Future<void> pumpTab(WidgetTester tester, ConfigState state) {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    return tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<ConfigBloc>.value(
          value: bloc,
          child: Scaffold(body: ConfigTab(state: state)),
        ),
      ),
    );
  }

  TextEditingController controllerWithText(WidgetTester tester, String text) =>
      tester
          .widgetList<TextField>(find.byType(TextField))
          .firstWhere((f) => f.controller?.text == text)
          .controller!;

  group('ConfigTab provider fields (C-B11)', () {
    testWidgets('an unrelated config reload keeps the key being typed', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      await pumpTab(tester, stateWith('••••••••abcd'));
      final apiKey = controllerWithText(tester, '••••••••abcd');
      await tester.enterText(
        find.byWidgetPredicate((w) => w is TextField && w.controller == apiKey),
        'AIzaSy-new-key-being-typed',
      );

      // e.g. the user toggled a model before saving: LoadConfigs returns a new providers list
      // with the same values, which used to reset the field to the stored key.
      await pumpTab(
        tester,
        stateWith(
          '••••••••abcd',
          models: [LLMModel(id: 'm1', providerId: 'p1')],
        ),
      );

      expect(apiKey.text, 'AIzaSy-new-key-being-typed');
    });

    testWidgets('a changed stored key is shown when the field was not edited', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      await pumpTab(tester, stateWith('••••••••abcd'));
      final apiKey = controllerWithText(tester, '••••••••abcd');

      await pumpTab(tester, stateWith('••••••••wxyz'));

      expect(apiKey.text, '••••••••wxyz');
    });
  });
}
