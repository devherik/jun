# Flutter Desktop Best Practices & Architecture (2026)

This document outlines the standard folder structures, state management choices, and desktop-specific patterns for **Project Jun (Client)**.

---

## 1. Folder Structure: Feature-First (Feature-Driven)

In 2026, Flutter development has moved away from "Layer-First" layouts (grouping all controllers, views, and repositories into separate project-wide folders) to **"Feature-First"** layouts. This keeps features self-contained, highly cohesive, and easy to refactor or delete.

### Recommended Layout:
```
lib/
├── main.dart                      # App entry point (initializes services)
├── src/
│   ├── app.dart                   # Root MaterialApp/MacosApp widget
│   ├── core/                      # Core shared resources (cross-feature)
│   │   ├── grpc/                  # gRPC channel setup and clients
│   │   ├── theme/                 # Design tokens (Colors, Typography)
│   │   ├── utils/                 # Extensions and helpers
│   │   └── widgets/               # Project-wide reusable UI components
│   └── features/                  # Feature modules
│       ├── chat/                  # Chat session feature
│       │   ├── data/              # RPC clients, message DTOs
│       │   ├── domain/            # Models, state definitions
│       │   └── presentation/      # Views, BLoCs, and widgets
│       ├── mcp/                   # MCP server configurations feature
│       │   ├── data/
│       │   └── presentation/
│       └── telemetry/             # Token and speed telemetry feature
│           ├── data/
│           └── presentation/
```

---

## 2. State Management: BLoC vs. Riverpod

Both **BLoC** and **Riverpod** are the gold standards of Flutter state management in 2026. Provider is in "maintenance-only" mode and should not be used for new projects.

### Comparison for Project Jun:

| Aspect | **BLoC (9.x)** | **Riverpod (3.x)** |
| :--- | :--- | :--- |
| **Model** | Event-Driven (Strict event-to-state stream) | Reactive (State notifier, annotations) |
| **gRPC Streams**| Ideal (Events maps 1-to-1 to gRPC stream frames) | Excellent (Using `StreamProvider`) |
| **Separation** | Rigid (UI knows zero business logic) | Moderate (UI binds to reactive providers) |
| **Testing** | Exceptional (via `bloc_test`) | High |

### Recommendation: **BLoC (or Cubit)**
Given that the Go sidecar uses an event-streaming gRPC protocol (`OnToken`, `OnToolStart`, `OnToolComplete`, etc.), BLoC maps **directly** to this flow. Each gRPC incoming stream chunk is dispatched as an `Event` to the BLoC, which outputs a updated UI `State`.

#### State flow structure:
```
   gRPC Stream Event (OnToken)  ===>  ChatBloc.add(ReceiveTokenEvent)
                                             ||
                                             v (Map event to state)
   ChatState (content updated)   <===  BlocBuilder (UI redraws token)
```

---

## 3. Desktop Best Practices

Running on Desktop (macOS, Windows, Linux) introduces constraints that differ from mobile development:

### A. Force Single Instance (Singleton Application)
*   **Why:** Multiple client windows running simultaneously will cause TCP port conflicts (binding to local `50051` multiple times) and corrupt the SQLite database locks.
*   **Decision:** Implement strict single-instance locking on boot.
*   **How:** Use platform locks on startup. If a second instance is launched:
    1.  Notify the existing instance via platform message hooks.
    2.  Use the `window_manager` package to bring the existing window to the foreground, restore it, and focus it.
    3.  Terminate the new instance immediately using `exit(0)`.

### B. Window State Preservation
*   **Why:** Desktop users expect the app to open in the same position and dimensions where they closed it.
*   **Decision:** Use `window_manager` in combination with `shared_preferences`.
*   **How:** Record window bounds (width, height, X, Y positions) on change/minimize, and restore them during the asynchronous bootstrapping loop in `main()`.

### C. Keyboard Navigation & Short-cuts
*   **Why:** Desktop efficiency relies on mouse-less navigation.
*   **Decision:** Map keybindings using Flutter's native `Shortcuts` and `Actions` widgets.
*   *Bindings for Jun:*
    *   `Ctrl + N` / `Cmd + N`: Create new chat session.
    *   `Ctrl + K` / `Cmd + K`: Open quick-search / Session list.
    *   `Esc`: Cancel current running workflow/action.

### D. Sidecar Lifecycle Sync
*   **Why:** If the Flutter UI crashes, the Go daemon sidecar must not be left running as a zombie process consuming CPU resources.
*   **Decision:** The sidecar should be run:
    *   *Option 1 (De-coupled):* Run daemon as a background service.
    *   *Option 2 (Managed):* Flutter spawns the `jun-daemon` binary as a subprocess on startup using `Process.start` and registers a listener on the window exit event to shut it down cleanly. (For development/simplicity, starting it independently is preferred; for release, a managed subprocess is highly recommended).

---

## 4. Bootstrapping Pattern in `main.dart`

Here is the clean initialization code structure for `main.dart` implementing the singleton window focus checks and state setups:

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import 'package:windows_single_instance/windows_single_instance.dart';
import 'package:unix_single_instance/unix_single_instance.dart';

import 'src/app.dart';

void main(List<String> args) async {
  // Ensure Flutter engine integrations are ready
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  // 1. Enforce single instance logic
  if (Platform.isLinux || Platform.isMacOS) {
    if (!await unixSingleInstance(args, _focusExistingWindow)) {
      exit(0);
    }
  } else if (Platform.isWindows) {
    await WindowsSingleInstance.ensureSingleInstance(
      args,
      "jun_desktop_workspace_unique_id",
      onSecondWindow: _focusExistingWindow,
    );
  }

  // 2. Configure default window dimensions
  WindowOptions windowOptions = const WindowOptions(
    size: Size(1100, 750),
    minimumSize: Size(800, 600),
    center: true,
    title: "Jun Sidecar Studio",
  );
  
  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  // 3. Boot app
  runApp(const JunApp());
}

// Brings the already running window instance to the front
void _focusExistingWindow(List<dynamic> args) async {
  if (await windowManager.isMinimized()) {
    await windowManager.restore();
  }
  await windowManager.show();
  await windowManager.focus();
}
```
