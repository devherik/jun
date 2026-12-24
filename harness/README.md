# Jun Harness

A local-first agent harness written in Go. `jun-harness` runs as a sidecar daemon on your machine and owns everything that matters: the ReAct agent loop, LLM calls, [MCP](https://modelcontextprotocol.io) server lifecycles, human-in-the-loop approvals and SQLite persistence. Any client can drive it over gRPC; the reference client is [`jun-client`](https://github.com/devherik/jun-client), a Flutter desktop app.

> **Status: pre-1.0.** The daemon is feature-complete for the MVP and covered by tests, but release packaging is still open (see [Status](#status)). Expect breaking changes to the proto contract until v1.0.

## Why this exists

Agent runtimes often give the model broad access and ask the human only when something breaks. Jun is built the other way around:

- **The human approves.** Unsafe terminal commands and every MCP tool call block on an explicit approval before they run.
- **Untrusted tools stay untrusted.** MCP servers start as `PENDING_AUDIT` and only run once a static audit or the user marks them `TRUSTED`.
- **Local by default.** One process, one SQLite file, loopback only. There is no cloud backend and no analytics; the only outbound traffic is to the LLM provider and MCP servers you configure.
- **Boring, inspectable engineering.** Clean Architecture, standard library first, raw SQL, errors as values.

## Features

- ReAct loop with server-streaming events (tokens, tool start/complete, approval requests, final answer), capped at 10 tool turns per request.
- Native tools: `rag_search` (SQLite FTS5), `read_file`, `write_file`, `list_directory`, `run_terminal_command`.
- MCP client for `stdio` and `SSE` servers, with process lifecycle management and a static code audit.
- LLM providers: **Gemini** and **Ollama**. Models are managed at runtime and can be overridden per request, with fallback to another model on availability errors.
- Input guardrails: prompt-injection patterns, token limits and parsing of `context:` attachment blocks.
- Context policy that trims history before each LLM call.
- Per-call telemetry (tokens, latency, tool status), stored locally.
- API keys encrypted at rest with AES-256-GCM.

## Quick start

Requirements: Go 1.26.6 or newer.

```bash
git clone https://github.com/devherik/jun-harness.git
cd jun-harness
go build -o bin/jun-daemon ./cmd/daemon
./bin/jun-daemon --dev
```

The daemon binds `127.0.0.1:50051` and writes a fresh bearer token to `~/.jun_daemon_token` (mode 0600) on every boot. Every RPC must send it:

```bash
grpcurl -plaintext \
  -proto infrastructure/rpc/proto/daemon.proto \
  -H "authorization: Bearer $(cat ~/.jun_daemon_token)" \
  127.0.0.1:50051 daemon.DaemonService/ListSessions
```

To get a usable agent, add a Gemini key (`SaveLLMProvider`) or point an Ollama provider at your local server, then select a model with `SetLLMModelActive`. The Flutter client does this through its settings dialog.

### Flags and environment

| Flag | Default | Purpose |
| :--- | :--- | :--- |
| `--port` | `50051` | gRPC port, always bound to loopback |
| `--config` | `config.json` | Path to the config file |
| `--db` | `jun.db` | Path to the SQLite database |
| `--token-file` | `~/.jun_daemon_token` | Where the per-boot bearer token is written |
| `--dev` | off | Verbose `slog` output and gRPC logging interceptors |

Development mode is also enabled by `DEVELOPMENT=true` or `JUN_ENV=development`.

### Files the daemon touches

| Path | Content |
| :--- | :--- |
| `jun.db` (`--db`) | Sessions, messages, providers, models, MCP servers, RAG index, telemetry, approvals |
| `config.json` (`--config`) | MCP servers and LLM providers, synced into the database. **API keys are never written back**; the file holds placeholders such as `YOUR_GEMINI_API_KEY_HERE` |
| `~/.jun_master_key` | Local key used to encrypt API keys in the database |
| `~/.jun_daemon_token` | Per-boot gRPC bearer token |

`jun.db`, `config.json` and `bin/` are git-ignored. Do not commit them.

## Architecture

The Flutter client (or any gRPC client) talks to a single Go process. Dependencies point inward; the domain imports nothing from outside the standard library.

```
 gRPC client (Flutter desktop, grpcurl, ...)
        |  127.0.0.1:50051, bearer token, unary + server-streaming
        v
 +--------------------------- jun-daemon ---------------------------+
 |  infrastructure/rpc        handlers, auth + logging interceptors  |
 |            |                                                      |
 |  core/usecase              workflow (ReAct), config sync, archive |
 |            |               ports.go = every interface             |
 |  core/domain               entities and rules, zero imports       |
 |            ^                                                      |
 |  adapters: persistence/sqlite | mcp | llm | security | tools      |
 +-----+-----------------+----------------+------------------+------+
       |                 |                |                  |
    SQLite           MCP servers      Gemini / Ollama     OS files and
    (WAL)            (stdio / SSE)                        shell (sandboxed)
```

```
jun-harness/
├── cmd/daemon/                  composition root, signal handling, graceful shutdown
├── core/
│   ├── domain/                  session, agent, MCP, LLM, telemetry, RAG chunker, guardrails, security settings
│   └── usecase/                 interactors; ports.go holds all repository/gateway interfaces
└── infrastructure/
    ├── persistence/sqlite/      raw SQL repositories, numbered migrations
    ├── mcp/                     stdio and SSE clients, manager, static audit, per-OS process handling
    ├── llm/                     Gemini and Ollama clients, schema normalization
    ├── rpc/                     gRPC handlers, mappers, approval registry, auth interceptor, proto
    ├── security/                AES-256-GCM encryptor, auth token
    ├── tools/                   sandboxed file and command executor
    └── config/                  config.json loader and writer
```

### The agent loop

`ExecuteWorkflow` is a server-streaming RPC. For each request the daemon:

1. Validates the prompt with the input guardrail and parses `context:` attachments.
2. Loads session history and trims it with the context policy.
3. Resolves the model: `model_override` from the request, otherwise the active model.
4. Calls the LLM. If it asks for a tool, the daemon dispatches it and loops. After 10 tool turns the model is told to answer without tools.
5. Streams events back as a protobuf `oneof`: `token`, `toolStart`, `toolComplete`, `toolApprovalRequired`, `finalResponse`, `error`.

Native tools run in-process and shadow an MCP tool of the same name. Everything else goes to MCP servers.

**Message sequence contract.** Clients parse stored history, so this order is stable: a tool call is an `AGENT` message with content `tool_call:{"name":...,"args":...}`, followed by a `TOOL` message with the output, then a normal `AGENT` message with the answer. Messages are immutable.

## Security model

| Layer | What it does |
| :--- | :--- |
| Loopback only | The listener binds `127.0.0.1`, never a public interface |
| Bearer token | 256-bit random token per boot, constant-time comparison, fail-closed when empty. Written only after the port is bound |
| Key handling | API keys encrypted with AES-256-GCM. `ListLLMProviders` returns masked keys; saving the unchanged mask keeps the stored key. The Gemini key travels in a header, never in the URL |
| Sandbox | `SANDBOXED` (default) confines file tools to a configured directory; `FREE` lifts that |
| Terminal HITL | Commands need approval unless they match the safe-command allowlist. Any command containing shell control characters (`; & \| \` $ < > ( )`, line breaks) always needs approval, even if its prefix is allowlisted |
| MCP trust | New servers are `PENDING_AUDIT`. The audit promotes one only if it read a local source entrypoint (`.js`, `.mjs`, `.cjs`, `.ts`, `.py`, `.go`) and found no network or shell use. Package runners (`npx`, `uvx`, `docker`) and compiled binaries stay pending until the user calls `TrustMCPServer` |
| MCP approvals | Each MCP tool call persists a `tool_approvals` row and blocks until `ApproveToolCall` |
| Lockdown | If the stored security policy cannot be read, all native file and terminal tools are disabled instead of falling back to defaults |

**Known limits.** Be honest about what this does not cover:

- Any process running as the same OS user can read `~/.jun_daemon_token`, `~/.jun_master_key` and `jun.db`. The token protects against other users and sandboxed processes, not against code running as you.
- Chat history is stored in plaintext in SQLite. Only API keys are encrypted.
- `FREE` mode plus an allowlisted command removes the human from the loop for that command. Use it deliberately.
- The prompt-injection guardrail is pattern-based and reduces risk; it is not a guarantee.
- Pinned versions for `npx` packages are the user's responsibility.

Found a vulnerability? Please open a private security advisory on GitHub instead of a public issue.

## RPC surface

The contract lives in [`infrastructure/rpc/proto/daemon.proto`](infrastructure/rpc/proto/daemon.proto), service `daemon.DaemonService`.

| Area | RPCs |
| :--- | :--- |
| Sessions | `CreateSession`, `GetSession`, `ListSessions`, `DeleteSession`, `UpdateSessionTitle`, `GetSessionMessages`, `ArchiveSession` |
| Agent | `ExecuteWorkflow` (server-streaming), `ApproveToolCall` |
| LLM | `SaveLLMProvider`, `ListLLMProviders`, `DeleteLLMProvider`, `SaveLLMModel`, `ListLLMModels`, `DeleteLLMModel`, `SetLLMModelActive` |
| MCP | `SaveMCPServer`, `ListMCPServers`, `DeleteMCPServer`, `TrustMCPServer`, `SyncConfiguration` |
| RAG | `IndexDocument`, `SearchDocuments`, `ListDocuments`, `DeleteDocument`, `ClearDocuments` |
| Security | `GetSecuritySettings`, `UpdateSecuritySettings`, `ListSafeCommands`, `AddSafeCommand`, `DeleteSafeCommand` |
| Telemetry | `GetLLMCalls`, `GetToolCalls` |

## Persistence

- SQLite through the pure-Go `modernc.org/sqlite` driver: no CGO, WAL mode, foreign keys on, a single writer connection.
- No ORM. Parameterized raw SQL with manual scanning. `sql.ErrNoRows` becomes a domain sentinel (such as `ErrSessionNotFound`) at the repository boundary.
- Schema changes are numbered migrations in `infrastructure/persistence/sqlite/migrations.go`, tracked in `PRAGMA user_version`. They are append-only: add an entry, never edit a released one. Seeds run inside migrations so they happen once. The daemon refuses to open a database newer than it understands.

## Development

```bash
go test ./...                                  # add -race before sending a PR
go test ./core/usecase -run TestName -v        # single test
gofmt -l . && go vet ./...                     # CI fails on unformatted code
```

CI (`.github/workflows/ci.yml`) runs formatting, `go vet`, proto compilation, `govulncheck`, the test suite and a daemon build.

### Changing the proto

Any proto change must regenerate both the Go stubs here and the Dart stubs in `jun-client`. `protoc` is expected under `bin/protoc-install`.

```bash
./bin/protoc-install/bin/protoc \
  --proto_path=infrastructure/rpc/proto --proto_path=bin/protoc-install/include \
  --go_out=infrastructure/rpc/pb --go_opt=paths=source_relative \
  --go-grpc_out=infrastructure/rpc/pb --go-grpc_opt=paths=source_relative \
  daemon.proto
```

### Adding a feature

1. Define or extend the port in `core/usecase/ports.go`.
2. Update the hand-written mocks (`mock_*_test.go`).
3. Write a failing test against the interactor.
4. Implement the adapter and make it pass.
5. Refactor, check context cancellation and resource cleanup.

### Engineering rules

1. `core/domain` has zero external imports.
2. Standard library first. No web frameworks.
3. Errors are values. No panic crosses a system boundary.
4. Everything crossing a boundary (gRPC, `config.json`, SQLite) is validated explicitly.
5. The UI never manages processes beyond starting and stopping the sidecar. Orchestration stays in the daemon.

## Design decisions

- **Sidecar instead of in-process.** Agent runtime, MCP child processes and persistence stay out of the UI process, so a slow tool never freezes the interface and memory is bounded per process.
- **gRPC on loopback.** Schema-checked contracts, generated clients and first-class streaming for tokens and agent steps.
- **Raw SQL.** Full control over queries and indexes, nothing hidden behind reflection.
- **Single writer with WAL.** SQLite allows one writer; making that explicit avoids `database is locked` errors while readers continue.
- **Native tools plus MCP.** `rag_search` queries the FTS5 index directly, so it runs in-process. File and shell tools run natively under `SecuritySettings`. Third-party capabilities go through MCP, where the trust and approval gates apply.
- **Protobuf `oneof` for stream events.** Type-safe pattern matching on the client, no hand-rolled JSON parsing.
- **Tool calls stored as messages.** History can be re-rendered and the exact role sequence rebuilt for the LLM on reload.

## Status

Done: core use cases, SQLite persistence and migrations, MCP subsystem with audit and approvals, gRPC contract and auth, security settings, telemetry.

Open before v1.0:

- Release bundles. The build script and release workflow live in `jun-client` (`scripts/build_all.sh`); Linux is verified, Windows is untested and macOS is blocked on an App Sandbox decision.
- End-to-end checklist on each OS (fresh launch, Gemini and Ollama, stdio and SSE MCP, approval flows, RAG, clean shutdown).
- Additional LLM providers. `OPENAI`, `ANTHROPIC` and `CUSTOM` exist as provider values in the schema, but no client implements them yet.

## Contributing

Issues and pull requests are welcome. This is a studio project maintained on a best-effort basis: there is no response-time commitment, and changes that conflict with the rules above (ORMs, heavy frameworks, tools that can delete without human approval) are unlikely to be merged.

## License

Apache License 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).

Part of [Olive Labs](https://olivelabs.cloud).
