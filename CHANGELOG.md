# Changelog

All notable changes to Jun will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html) (pre-1.0: minor/patch releases may still break the proto contract until `v1.0.0`).

## [0.1.0] - 2026-12-24

Initial public open-source monorepo release under Apache License 2.0 (`Herik Colares (Olive Labs)`).

### Added
- **Go Sidecar Daemon (`harness/`):**
  - Clean Architecture ReAct agent loop over loopback gRPC (`127.0.0.1:50051`) with server-streaming events (`token`, `toolStart`, `toolComplete`, `toolApprovalRequired`, `finalResponse`, `error`).
  - Per-boot 256-bit bearer token authentication (`~/.jun_daemon_token`, mode `0600`) with constant-time validation.
  - Native tools (`rag_search`, `read_file`, `write_file`, `list_directory`, `run_terminal_command`) with `os.Root` sandboxing and fail-closed HITL approvals.
  - MCP client for `stdio` and `SSE` transports with static local-source code auditing, namespaced tool routing, and per-call HITL approval gates.
  - Gemini and Ollama LLM provider support with per-request model override and typed availability fallback.
  - Pure-Go SQLite persistence (`modernc.org/sqlite`, WAL mode, parameterized raw SQL, versioned append-only migrations, FTS5 RAG index, and per-call telemetry).
  - AES-256-GCM `v2:` encryption at rest with record-scoped AAD for API keys and MCP credentials.
- **Flutter Desktop Client (`client/`):**
  - 2-pane desktop workspace (`LeftSidebar` + `CenterWorkspace`) with streamed markdown, collapsible tool execution cards, HITL approval banners, attachment composer, and consolidated settings dialog (`Ctrl/Cmd + ,`).
  - Automatic sidecar daemon lifecycle management (`SidecarProcessManager` + `SidecarBloc`).
- **Build & CI:**
  - Unified `scripts/build_all.sh` bundle builder and GitHub Actions workflows for Go (`-race`, `govulncheck`), Flutter, security guards (`gitleaks`, forbidden-file check), and Linux/Windows releases.

### Breaking Changes
- **`JUN_ENCRYPTION_KEY` passphrase derivation (`IMP-14`):** Non-hex passphrases supplied via `JUN_ENCRYPTION_KEY` now derive their 32-byte key using PBKDF2-HMAC-SHA256 (600,000 iterations) instead of legacy SHA-256. 64-character hex keys are unaffected. Secrets previously encrypted with a non-hex passphrase must be re-entered.
