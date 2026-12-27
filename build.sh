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
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
xcrun swiftc -O -swift-version 5 -target "$(uname -m)-apple-macos13.0" \
    Sources/*.swift -o "$APP/Contents/MacOS/ClipPeek"
xattr -cr "$APP"
# "-" signs locally. To avoid Keychain prompts after rebuilds, pass your own:
#   SIGN_ID="Apple Development: you@example.com" bash build.sh
codesign --force --options runtime --entitlements ClipPeek.entitlements --sign "${SIGN_ID:--}" "$APP"

codesign --verify --strict "$APP"
ENTITLEMENTS="$(codesign -d --entitlements - --xml "$APP" 2>/dev/null)"
if [[ "$ENTITLEMENTS" != *com.apple.security.app-sandbox* || "$ENTITLEMENTS" == *com.apple.security.network* ]]; then
    echo "Sandbox check FAILED: do not use this build." >&2
    exit 1
fi
echo "Built $APP: sandboxed, with no network permission."

if [[ "${1:-}" == install ]]; then
    pkill -x ClipPeek || true
    rm -rf "/Applications/$APP"
    ditto "$APP" "/Applications/$APP"
    open "/Applications/$APP"
    echo "Installed and opened."
fi
