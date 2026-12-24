# Project Context: Desktop AI Agent Harness (Codename: Sidecar)

## 1. Architectural Strategy
The system uses a **Decoupled Multi-Process Sidecar Architecture** to isolate the high-performance local AI runtime from the presentation layer.

*   **Frontend (The Presenter):** Written in Flutter. It is a desktop-only application (macOS, Windows, Linux) functioning as an intelligent presentation layer. It manages rendering, user input loops, system markdown parsing, and configuration modifications.
*   **Backend (The Engine):** A standalone native Go Daemon running locally. It is the single source of truth for business logic, agent orchestration, persistence, and external system connectivity.
*   **IPC Protocol:** gRPC over a localhost loopback connection. Real-time streaming data (such as LLM tokens and agent phase steps) uses server-streaming RPCs.

## 2. Technical Stack Constraints
*   **Go Subsystem:** Pure standard library where possible. Zero heavy API web frameworks. Errors are strictly treated as values. Panics are forbidden at the system boundary.
*   **Flutter Subsystem:** Business logic must be separated from UI widgets using clear presentation patterns (e.g., BLoC or Custom Hooks). Widgets must be pure consumers of the stream state.
*   **Persistence:** Local SQLite database embedded inside the Go daemon. No complex Object-Relational Mappers (ORMs). Databases are queried via raw parameterized SQL or compile-time checked code generators (`sqlc`).
*   **Model Context Protocol (MCP):** The Go engine functions as an MCP Client. It manages the full lifecycle of external `stdio` binaries (Node.js, Python, Rust executables) and network connections (`SSE`).

## 3. Core Architectural Constraints
1.  **The Dependency Rule:** The core domain logic inside the Go daemon must have zero external dependencies. It does not know about gRPC, SQLite, or Flutter.
2.  **Concurrency Isolation:** The Go daemon handles thread pools, long-lived child processes, and file I/O. The Flutter UI must never handle process lifecycles.
3.  **Deterministic Boundaries:** All communications across the IPC (gRPC) and system boundaries (Config JSON, SQLite) must pass through strict schema validation layers.
