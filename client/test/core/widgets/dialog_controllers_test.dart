// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/core/widgets/dialog_controllers.dart';

void main() {
  testWidgets(
    'controllers live as long as the dialog and are disposed once it is gone (C-B12)',
    (tester) async {
      late List<TextEditingController> captured;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => DialogControllers(
                  initialTexts: const ['title', ''],
                  builder: (dialogCtx, controllers) {
                    captured = controllers;
                    return AlertDialog(
                      content: TextField(controller: controllers[0]),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(),
                          child: const Text('Close'),
                        ),
                      ],
                    );
                  },
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(captured.map((c) => c.text), ['title', '']);

      await tester.tap(find.text('Close'));
      // During the exit animation the TextField still uses its controller: it must be alive.
      await tester.pump(const Duration(milliseconds: 50));
      expect(() => captured[0].addListener(() {}), returnsNormally);

      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      // Once the route is gone, every controller is disposed (no leak).
      for (final c in captured) {
        expect(() => c.addListener(() {}), throwsFlutterError);
      }
    },
  );
}
