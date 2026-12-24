# Security Policy

## Supported Versions

Jun is currently pre-1.0. Security fixes are applied to the latest `main` branch and the most recent `v0.x` release.

| Version | Supported |
| :--- | :---: |
| `main` / latest `v0.x` | Yes |
| Older tags | No |

## Reporting a Vulnerability

**Please do not open a public GitHub issue for security vulnerabilities.**

Use GitHub's **Private Vulnerability Reporting** (Security Advisories) on this repository:
1. Go to the **Security** tab of `devherik/jun`.
2. Select **Advisories** → **Report a vulnerability**.
3. Include reproduction steps, affected component (`harness/` or `client/`), and impact.

This is an independent studio project maintained on a best-effort basis; expect an initial acknowledgment within 7 days.

## Security Boundaries & Out-of-Scope Items

Jun is a **local-first desktop application**. The following are documented architectural limits rather than security bugs:

- **Same-user OS processes:** Any process executing under the same OS user account can read `~/.jun_daemon_token`, `~/.jun_master_key`, and `jun.db`. The loopback token and file permissions (`0600`) defend against other OS users and sandboxed processes, not local code running as you.
- **Plaintext conversation history:** Only LLM API keys and MCP server credentials (`env`/`headers`) are encrypted at rest; chat messages and RAG chunks are stored in plaintext SQLite.
- **User-enabled `FREE` mode or broad allowlist prefixes:** Switching the sandbox to `FREE` or adding broad safe-command prefixes is an explicit user trust decision.
- **Prompt-injection guardrails:** Pattern-based guardrails reduce risk but are not a hard security boundary — HITL approval gates are the primary defense.
