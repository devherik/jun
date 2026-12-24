// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';

import 'core/theme/theme.dart';
import 'features/chat/presentation/chat_view.dart';

/// Root Application Widget.
class JunApp extends StatelessWidget {
  const JunApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jun Studio',
      debugShowCheckedModeBanner: false,
      theme: JunTheme.lightTheme,
      home: const ChatView(),
    );
  }
}
