# Jun Client

The Flutter desktop client for [Jun](https://github.com/devherik/jun-harness), a local-first agent harness. The client is a pure presentation layer: it renders conversations, tool activity and approval prompts, and sends every decision to the Go daemon (`jun-harness`) over gRPC on loopback. It holds no agent logic.

Targets Linux, macOS and Windows. There is no mobile or web build.

> **Status: pre-1.0.** Release bundling is still open (see [Status](#status)). Today you run it from source.

## Quick start

Requirements: Flutter (Dart SDK `^3.12.2`) with desktop support enabled for your OS, and Go 1.26.6+ to build the daemon.

```bash
# the two repositories are expected side by side
git clone https://github.com/devherik/jun-harness.git
git clone https://github.com/devherik/jun-client.git

cd jun-harness && go build -o bin/jun-daemon ./cmd/daemon && cd ..
cd jun-client && flutter pub get && flutter run -d linux   # or macos / windows
```

On launch the client probes `127.0.0.1:50051`. If nothing is listening it starts `../jun-harness/bin/jun-daemon` itself and stops it when you quit. Open **Settings** (`Ctrl/Cmd + ,`) to add a Gemini key or an Ollama endpoint and choose a model.

## How it connects to the daemon

`lib/src/core/config/app_config.dart` is the single source for host, port and mode, shared by the launcher and the gRPC client. The host is `127.0.0.1`, never `localhost`, to avoid IPv6 resolution surprises.

| | Dev (`!kReleaseMode`) | Release |
| :--- | :--- | :--- |
| Daemon binary | `../jun-harness/bin/jun-daemon` | Looked up next to the executable only, never relative to the working directory |
| Data | `jun.db` and `config.json` from the `jun-harness` checkout, the same files `go run ./cmd/daemon` uses | `~/.jun/` (mode 0700), passed to the daemon as absolute `-db` and `-config` paths |

**Authentication.** The daemon generates a bearer token on every boot and writes it to `~/.jun_daemon_token` (mode 0600). `lib/src/core/grpc/daemon_auth_token.dart` re-reads that file on each call and sends `authorization: Bearer <token>`, so a daemon restart needs no client restart.

**Process lifecycle.** `SidecarProcessManager` (TCP probe, binary resolution, spawn, shutdown) and `SidecarBloc` are the only place the client touches a process, and only to start and stop the daemon. A status banner in the sidebar footer shows connected, starting or failed with a retry action.

## Architecture

Feature-first layout with BLoC. Widgets are pure consumers of BLoC state; there is no business logic in them. See [`FLUTTER_BEST_PRACTICES.md`](FLUTTER_BEST_PRACTICES.md) for the conventions and why BLoC was chosen over Riverpod.

```
lib/src/
├── core/
│   ├── config/        AppConfig
│   ├── grpc/          DaemonClient interface, GrpcDaemonClient, auth token, generated/ stubs
│   ├── sidecar/       SidecarProcessManager, SidecarBloc
│   └── utils/         Result type used by repositories
└── features/chat/
    ├── domain/        repository interfaces
    ├── data/          gRPC-backed repository implementations
    └── presentation/  ChatBloc, ConfigBloc, RagBloc, PromptBloc and widgets
```

The workspace is two panes, `LeftSidebar` and `CenterWorkspace`. Configuration lives in `SettingsDialog`: LLM models, MCP servers, RAG documents, session telemetry and desktop preferences.

## Rendering the agent's work

The chat shows tool activity instead of hiding it. This relies on the daemon's **message sequence contract**: a tool call is stored as an `AGENT` message with content `tool_call:{"name":...,"args":...}`, followed by a `TOOL` message with the output, then a normal `AGENT` message with the answer. Don't change this casually; both repositories depend on it.

| Message | Rendering |
| :--- | :--- |
| `AGENT`, content starts with `tool_call:` | Not a chat bubble. Parse `name` and `args` and show a collapsible card with the arguments as formatted JSON, plus a spinner while no `TOOL` message has followed |
| `TOOL` | Nested under the preceding card as a read-only output block, with a copy action and a failure state |
| Any other `AGENT` | Markdown, with code highlighting, tables and lists |

Live runs arrive through the `ExecuteWorkflow` stream. `WorkflowResponse` is a protobuf `oneof`, handled with pattern matching:

```dart
await for (final response in stream) {
  switch (response.whichEvent()) {
    case WorkflowResponse_Event.token:                // append text chunk
    case WorkflowResponse_Event.toolStart:            // show "running" card
    case WorkflowResponse_Event.toolComplete:         // fill in output and duration
    case WorkflowResponse_Event.toolApprovalRequired: // open the approval dialog
    case WorkflowResponse_Event.finalResponse:        // leave the loading state
    case WorkflowResponse_Event.error:                // show the error
    case WorkflowResponse_Event.notSet:
      break;
  }
}
```

### Human-in-the-loop approvals

When the daemon needs consent (an MCP tool call or an unsafe terminal command), it emits `toolApprovalRequired` and blocks. The client shows the server, tool name and JSON arguments, with **Approve** and **Reject**, and answers through the unary `ApproveToolCall` RPC:

```dart
await client.approveToolCall(
  approvalId: event.approvalId,
  approved: true, // false to reject
  // markSafe: true also adds a terminal command to the safe-command allowlist
);
```

The workflow stays blocked until this call arrives.

## Development

```bash
flutter pub get
flutter run -d linux
flutter test                                            # all tests
flutter test test/features/chat/presentation/chat_bloc_test.dart
flutter test --plain-name "test description"
dart format --output=none --set-exit-if-changed .       # CI format check
flutter analyze
```

Tests use `bloc_test` and `mocktail`, and the test tree mirrors `lib/`. CI (`.github/workflows/ci.yml`) runs `flutter pub get`, the format check, `flutter analyze` and `flutter test`.

### Regenerating the gRPC stubs

The contract lives in the daemon repository (`jun-harness/infrastructure/rpc/proto/daemon.proto`). After any proto change, regenerate **both** the Go and Dart stubs. For Dart, with `dart pub global activate protoc_plugin` done once:

```bash
../jun-harness/bin/protoc-install/bin/protoc \
  --proto_path=../jun-harness/infrastructure/rpc/proto \
  --dart_out=grpc:lib/src/core/grpc/generated \
  daemon.proto
```

## Building a release bundle

`scripts/build_all.sh` builds the daemon and the client for the OS it runs on and packages them together. Flutter cannot cross-compile desktop apps, so run it once per platform.

```bash
scripts/build_all.sh                 # runs the Go and Flutter tests first
scripts/build_all.sh --skip-tests
HARNESS_DIR=/path/to/jun-harness VERSION=0.2.0 scripts/build_all.sh
```

It writes `dist/jun-<version>-<os>-<arch>.tar.gz` (Linux) or `.zip` (Windows), plus a `.sha256` file. The daemon is placed next to the client executable, which is the only place a release build looks for it. The daemon is built with `CGO_ENABLED=0` (its SQLite driver is pure Go).

Pushing a `v*` tag runs `.github/workflows/release.yml`, which builds the bundles and creates a pre-release. Running the workflow manually builds and uploads artifacts without releasing. The workflow checks out `devherik/jun-harness` next to this repository; if that repository is private, add a `HARNESS_REPO_TOKEN` secret.

Builds are **unsigned**. Expect a SmartScreen warning on Windows.

**Verified so far:** the Linux bundle builds, its checksum matches, and the packaged daemon boots, listens and shuts down cleanly. **Not yet verified:** Windows bundle, the release workflow on GitHub, and the full clean-machine checklist.

**macOS is not released yet.** `macos/Runner/Release.entitlements` enables the App Sandbox, which prevents the app from spawning the daemon, binding a port and reading `~/.jun_daemon_token`. Shipping a macOS build needs a decision on that entitlement and a test on a Mac. The script already supports macOS.

## Constraints

- All orchestration (agent loop, MCP, persistence, approvals) lives in the daemon. The client never manages processes beyond starting and stopping it.
- Business logic stays out of widgets.
- Everything crossing the gRPC boundary goes through explicit validation.

## Status

Working: chat workspace with streamed tokens and tool cards, model selection, MCP and RAG management, approval dialogs, telemetry view, daemon auto-start.

Open before v1.0: macOS packaging (see above), a first run of the release workflow, and a clean-machine end-to-end pass on each OS.

## Contributing

Issues and pull requests are welcome. This is a studio project maintained on a best-effort basis, with no response-time commitment.

## License

Apache License 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).

Part of [Olive Labs](https://olivelabs.cloud).
