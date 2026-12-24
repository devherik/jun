# Contributing to Jun

Thanks for your interest in contributing to Jun! This is an independent studio project maintained on a best-effort basis, so clear, focused, well-tested pull requests are the fastest way to get changes merged.

## Architectural Rules

Please keep changes aligned with the project's core invariants:

1. **Clean Architecture (`harness/`):** Dependencies point inward. `harness/core/domain` has zero external imports; all ports live in `harness/core/usecase/ports.go`.
2. **Standard library first, no ORM:** Parameterized raw SQL with manual scanning and append-only numbered migrations (`PRAGMA user_version`).
3. **Errors are values:** Wrap with context (`%w`); no panics crossing system boundaries.
4. **Explicit boundary validation:** Everything crossing gRPC, `config.json`, or SQLite is validated explicitly.
5. **Client stays thin (`client/`):** All orchestration, persistence, MCP lifecycles, and approvals belong in `harness/`. Widgets consume BLoC/Cubit state and never import `data/`.
6. **Human-in-the-loop safety:** Changes that bypass HITL approval gates or add unapproved destructive actions will not be merged.

## Development Setup & Verification

### Go daemon (`harness/`)

```bash
cd harness
gofmt -l .
go vet ./...
go test -race ./...
go build -o bin/jun-daemon ./cmd/daemon
```

### Flutter desktop client (`client/`)

```bash
cd client
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

## Updating the Protobuf Contract

The gRPC contract lives in `harness/infrastructure/rpc/proto/daemon.proto`. Any change must regenerate **both** Go and Dart stubs in the same PR.

Install `protoc` (`v26.1+`), `protoc-gen-go@v1.36.11`, `protoc-gen-go-grpc@v1.6.2`, and `dart pub global activate protoc_plugin`, then run from the repo root:

```bash
# Go stubs
protoc \
  --proto_path=harness/infrastructure/rpc/proto \
  --go_out=harness/infrastructure/rpc/pb --go_opt=paths=source_relative \
  --go-grpc_out=harness/infrastructure/rpc/pb --go-grpc_opt=paths=source_relative \
  daemon.proto

# Dart stubs
protoc \
  --proto_path=harness/infrastructure/rpc/proto \
  --dart_out=grpc:client/lib/src/core/grpc/generated \
  daemon.proto
```

## Licensing & Sign-off

All contributions are licensed under the **Apache License 2.0** (see [LICENSE](LICENSE)). By submitting a pull request, you certify that you have the right to submit the work under Apache-2.0 (Developer Certificate of Origin). Include the SPDX header on new source files:

```text
// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0
```
