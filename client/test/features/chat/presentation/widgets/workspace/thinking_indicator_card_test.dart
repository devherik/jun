// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/presentation/widgets/workspace/thinking_indicator_card.dart';

void main() {
  group('ThinkingIndicatorCard Widget Tests (The River of Thoughts)', () {
    testWidgets('renders serene thinking text and progress indicator', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: ThinkingIndicatorCard())),
      );

      expect(find.text('Thoughts are flowing...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.water_drop_outlined), findsOneWidget);
    });
  });
}
