# Jun

A local-first desktop AI agent harness built around explicit human control, clean boundaries, and inspectable engineering.

Jun splits into two processes in one repository:

- **[`harness/`](harness/README.md)** — Go sidecar daemon (`jun-daemon`). Owns everything that matters: the ReAct agent loop, LLM calls (Gemini and Ollama), [MCP](https://modelcontextprotocol.io) server lifecycles, human-in-the-loop (HITL) approvals, SQLite persistence (raw SQL + FTS5 RAG), and encrypted credential storage.
- **[`client/`](client/README.md)** — Flutter desktop UI (Linux, macOS, Windows). Pure presentation layer that talks to the daemon over loopback gRPC (`127.0.0.1:50051`). Holds no agent logic and manages no processes beyond spawning and stopping the sidecar.

> **Status: pre-1.0 (`v0.1.0`).** The core daemon and desktop client are working and test-covered. Expect breaking changes to the gRPC/protobuf contract until `v1.0.0`.

## Why Jun exists

- **The human approves:** Unsafe terminal commands and every MCP tool call block fail-closed on explicit approval before execution.
- **Untrusted tools stay untrusted:** New MCP servers start as `PENDING_AUDIT` and only run after static local-source auditing or explicit user trust (`TrustMCPServer`).
- **Local by default:** One daemon, one SQLite database, loopback-only gRPC (`127.0.0.1`), zero telemetry backends. Outbound traffic goes only to the LLM providers and MCP servers you configure.
- **Boring, inspectable engineering:** Clean Architecture, Go standard library first, parameterized raw SQL (no ORM), errors as values, BLoC state management on desktop.

## Repository layout

```text
jun/
├── harness/          # Go daemon (module github.com/devherik/jun/harness)
├── client/           # Flutter desktop client
├── docs/             # Architecture constraints, domain model, and UI design spec
├── scripts/          # Unified desktop + daemon bundle builder (build_all.sh)
└── .github/          # CI, security guards, release pipeline, issue/PR templates
```

## Quick start

**Requirements:** Go `1.27.5+`, Flutter with desktop support enabled (Dart SDK `^3.13.0`).

```bash
git clone https://github.com/devherik/jun.git
cd jun

# 1. Build the Go daemon
cd harness && go build -o bin/jun-daemon ./cmd/daemon && cd ..

# 2. Run the Flutter desktop client (auto-spawns ../harness/bin/jun-daemon)
cd client && flutter pub get && flutter run -d linux   # or macos / windows
```

Open **Settings** (`Ctrl/Cmd + ,`) to add a Gemini API key or point to a local Ollama server and activate a model.

### Building a release bundle

```bash
scripts/build_all.sh               # runs Go (-race) + Flutter tests, builds & packages dist/
scripts/build_all.sh --skip-tests
```

## Security model & known limits

| Layer | Behavior |
| :--- | :--- |
| Loopback gRPC | Binds `127.0.0.1` only, never a public interface |
| Per-boot auth | 256-bit random bearer token written to `~/.jun_daemon_token` (`0600`), constant-time verified |
| Secrets at rest | API keys and MCP env/headers encrypted with AES-256-GCM (`v2:` record-scoped AAD, PBKDF2 passphrase derivation) |
| File sandbox | `SANDBOXED` mode (default) confines native file tools via `os.Root` |
| Terminal & MCP HITL | Fail-closed approval gate; shell control characters always require approval |

**Known limits (be aware before running):**
- Any process running as your same OS user can read `~/.jun_daemon_token`, `~/.jun_master_key`, and `jun.db`.
- Chat history is stored in plaintext in SQLite; only API keys and MCP credentials are encrypted.
- Ollama tool calling is not yet implemented (text chat works; Gemini supports full tool calling).
- macOS release bundles are not yet published due to App Sandbox entitlement constraints in `client/macos/Runner/Release.entitlements`.

See [SECURITY.md](SECURITY.md) for vulnerability reporting.

## Contributing & License

- Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
- Licensed under the **Apache License 2.0**. See [LICENSE](LICENSE) and [NOTICE](NOTICE).

Copyright 2026 Herik Colares ([Olive Labs](https://olivelabs.cloud)).
