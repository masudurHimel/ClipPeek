#!/bin/bash
# Runs the storage and version checks. Uses a temporary file; no Keychain, no network.
set -euo pipefail
cd "$(dirname "$0")"
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
xcrun swiftc -swift-version 5 Shared/*.swift Sources/HistoryStore.swift Sources/UpdateChecker.swift \
    Tests/main.swift -o "$OUT/tests"
"$OUT/tests"
