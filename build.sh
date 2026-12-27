#!/bin/bash
# Builds ClipPeek.app next to this script, using only Apple's tools. Downloads nothing.
#   bash build.sh            build and verify
#   bash build.sh install    also copy to /Applications and open it
set -euo pipefail
cd "$(dirname "$0")"

if ! xcrun --find swiftc >/dev/null 2>&1; then
    echo "Swift is missing. Run: xcode-select --install" >&2
    exit 1
fi

APP=ClipPeek.app
HELPER="$APP/Contents/XPCServices/ClipPeekUpdater.xpc"
TARGET="$(uname -m)-apple-macos13.0"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$HELPER/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
cp Updater/Info.plist "$HELPER/Contents/Info.plist"
xcrun swiftc -O -swift-version 5 -target "$TARGET" \
    Shared/*.swift Sources/*.swift -o "$APP/Contents/MacOS/ClipPeek"
xcrun swiftc -O -swift-version 5 -target "$TARGET" \
    Shared/*.swift Updater/main.swift -o "$HELPER/Contents/MacOS/ClipPeekUpdater"
xattr -cr "$APP"
# "-" signs locally. To avoid Keychain prompts after rebuilds, pass your own:
#   SIGN_ID="Apple Development: you@example.com" bash build.sh
codesign --force --options runtime --entitlements Updater/Updater.entitlements --sign "${SIGN_ID:--}" "$HELPER"
codesign --force --options runtime --entitlements ClipPeek.entitlements --sign "${SIGN_ID:--}" "$APP"

codesign --verify --strict --deep "$APP"
ENTITLEMENTS="$(codesign -d --entitlements - --xml "$APP" 2>/dev/null)"
if [[ "$ENTITLEMENTS" != *com.apple.security.app-sandbox* || "$ENTITLEMENTS" == *com.apple.security.network* ]]; then
    echo "Sandbox check FAILED: do not use this build." >&2
    exit 1
fi
HELPER_ENTITLEMENTS="$(codesign -d --entitlements - --xml "$HELPER" 2>/dev/null)"
if [[ "$HELPER_ENTITLEMENTS" != *com.apple.security.app-sandbox* ]]; then
    echo "Updater sandbox check FAILED: do not use this build." >&2
    exit 1
fi
echo "Built $APP: sandboxed, with no network permission. Only its update helper can connect."

if [[ "${1:-}" == install ]]; then
    pkill -x ClipPeek || true
    rm -rf "/Applications/$APP"
    ditto "$APP" "/Applications/$APP"
    open "/Applications/$APP"
    echo "Installed and opened."
fi
