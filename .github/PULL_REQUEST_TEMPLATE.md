## Summary
- What changed and why?

## Scope
- [ ] `harness/` (Go daemon)
- [ ] `client/` (Flutter desktop app)
- [ ] `proto` contract (both Go and Dart stubs regenerated)
- [ ] Docs / CI / Scripts

## Verification
- [ ] `cd harness && gofmt -l . && go vet ./... && go test -race ./...`
- [ ] `cd client && dart format --output=none --set-exit-if-changed . && flutter analyze && flutter test`
- [ ] No secrets, `.db`, `.env`, or local `config.json` files included

## Licensing
- [ ] New source files include the Apache-2.0 SPDX header (`SPDX-License-Identifier: Apache-2.0`).
- [ ] I certify that I have the right to contribute this work under the Apache License 2.0.
