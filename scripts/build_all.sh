#!/usr/bin/env bash
# Copyright 2026 Herik Colares (Olive Labs)
# SPDX-License-Identifier: Apache-2.0
#
# Builds the Go daemon (harness/) and the Flutter desktop client (client/) for the host OS
# and packages them together into dist/.
#
# Flutter cannot cross-compile desktop apps, so each OS runs this script on its own runner
# (see .github/workflows/release.yml). The daemon goes next to the client executable, which is
# the only place a release build looks for it (SidecarProcessManager.daemonBinaryCandidates).
#
# Usage: scripts/build_all.sh [--skip-tests]
# Env:   VERSION      release label used in the archive name (default: version from client/pubspec.yaml)
#        DIST_DIR     output directory (default: dist)
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HARNESS_DIR="${HARNESS_DIR:-$REPO_ROOT/harness}"
CLIENT_DIR="${CLIENT_DIR:-$REPO_ROOT/client}"
DIST_DIR="${DIST_DIR:-$REPO_ROOT/dist}"
RUN_TESTS=1
[[ "${1:-}" == "--skip-tests" ]] && RUN_TESTS=0

[[ -d "$HARNESS_DIR" ]] || { echo "error: harness directory not found: $HARNESS_DIR" >&2; exit 1; }
[[ -d "$CLIENT_DIR" ]]  || { echo "error: client directory not found: $CLIENT_DIR" >&2; exit 1; }

VERSION="${VERSION:-$(sed -n 's/^version: *\([0-9][^+ ]*\).*/\1/p' "$CLIENT_DIR/pubspec.yaml" | head -n1)}"
[[ -n "$VERSION" ]] || { echo "error: could not determine version" >&2; exit 1; }

case "$(uname -s)" in
  Linux)                 OS=linux;   DAEMON=jun-daemon ;;
  Darwin)                OS=macos;   DAEMON=jun-daemon ;;
  MINGW*|MSYS*|CYGWIN*)  OS=windows; DAEMON=jun-daemon.exe ;;
  *) echo "error: unsupported OS $(uname -s)" >&2; exit 1 ;;
esac
case "$(uname -m)" in
  x86_64|amd64)  ARCH=x64 ;;
  arm64|aarch64) ARCH=arm64 ;;
  *) ARCH="$(uname -m)" ;;
esac
NAME="jun-${VERSION}-${OS}-${ARCH}"

echo "==> Building $NAME (repo: $REPO_ROOT)"
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR/stage"

if [[ $RUN_TESTS -eq 1 ]]; then
  echo "==> Tests"
  (cd "$HARNESS_DIR" && go test -race ./...)
  (cd "$CLIENT_DIR" && flutter test)
fi

echo "==> Daemon"
# modernc.org/sqlite is pure Go, so the daemon builds without CGO and runs without libc coupling.
(cd "$HARNESS_DIR" && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o "$DIST_DIR/$DAEMON" ./cmd/daemon)

echo "==> Client"
cd "$CLIENT_DIR"
flutter pub get
flutter build "$OS" --release

case "$OS" in
  linux)   BUNDLE="$CLIENT_DIR/build/linux/$ARCH/release/bundle" ;;
  macos)   BUNDLE="$CLIENT_DIR/build/macos/Build/Products/Release/jun_client.app" ;;
  windows) BUNDLE="$CLIENT_DIR/build/windows/$ARCH/runner/Release" ;;
esac
[[ -d "$BUNDLE" ]] || { echo "error: expected bundle not found: $BUNDLE" >&2; exit 1; }

echo "==> Package"
ROOT="$DIST_DIR/stage/$NAME"
mkdir -p "$ROOT"
cp -R "$BUNDLE" "$ROOT/"
# Place the daemon beside the client executable inside the copied bundle.
if [[ "$OS" == macos ]]; then
  INNER="$ROOT/$(basename "$BUNDLE")/Contents/MacOS"
else
  INNER="$ROOT/$(basename "$BUNDLE")"
fi
cp "$DIST_DIR/$DAEMON" "$INNER/$DAEMON"
chmod +x "$INNER/$DAEMON"
cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/NOTICE" "$ROOT/"

case "$OS" in
  linux)
    tar -C "$DIST_DIR/stage" -czf "$DIST_DIR/$NAME.tar.gz" "$NAME"
    ARCHIVE="$NAME.tar.gz" ;;
  macos)
    # ditto keeps the code signature, symlinks and permissions that zip loses.
    ditto -c -k --keepParent "$ROOT" "$DIST_DIR/$NAME.zip"
    ARCHIVE="$NAME.zip" ;;
  windows)
    powershell.exe -NoProfile -Command \
      "Compress-Archive -Path '$(cygpath -w "$ROOT")' -DestinationPath '$(cygpath -w "$DIST_DIR/$NAME.zip")'"
    ARCHIVE="$NAME.zip" ;;
esac

rm -rf "$DIST_DIR/stage" "$DIST_DIR/$DAEMON"
( cd "$DIST_DIR" && { sha256sum "$ARCHIVE" 2>/dev/null || shasum -a 256 "$ARCHIVE"; } > "$ARCHIVE.sha256" )
echo "==> Done: $DIST_DIR/$ARCHIVE"
