#!/bin/bash
# Runs the storage checks. Uses a temporary file and does not touch the Keychain.
set -euo pipefail
cd "$(dirname "$0")"
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
xcrun swiftc -swift-version 5 Sources/HistoryStore.swift Tests/main.swift -o "$OUT/tests"
"$OUT/tests"
