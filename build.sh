#!/bin/bash
# Builds ClipPeek.app next to this script, using only Apple's tools. Downloads nothing.
#   bash build.sh            build and verify
#   bash build.sh install    also copy to /Applications and open it
#   bash build.sh universal  build for both Apple silicon and Intel
set -euo pipefail
cd "$(dirname "$0")"

if ! xcrun --find swiftc >/dev/null 2>&1; then
    echo "Swift is missing. Run: xcode-select --install" >&2
    exit 1
fi

APP=ClipPeek.app
HELPER="$APP/Contents/XPCServices/ClipPeekUpdater.xpc"
ARCHS=("$(uname -m)")
if [[ "${1:-}" == universal ]]; then ARCHS=(arm64 x86_64); fi
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# compile <output> <sources...>: one binary holding every architecture in ARCHS, compiled side by side
compile() {
    local output="$1" name arch job slices=() jobs=()
    name="$(basename "$output")"
    shift
    for arch in "${ARCHS[@]}"; do
        xcrun swiftc -O -swift-version 5 -target "$arch-apple-macos13.0" "$@" -o "$WORK/$name-$arch" &
        jobs+=($!)
        slices+=("$WORK/$name-$arch")
    done
    for job in "${jobs[@]}"; do wait "$job"; done
    lipo -create "${slices[@]}" -output "$output"
}

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$HELPER/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
cp Assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Updater/Info.plist "$HELPER/Contents/Info.plist"
# Info.plist is the only place the version is set.
VERSION="$(plutil -extract CFBundleShortVersionString raw Info.plist)"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$HELPER/Contents/Info.plist"
compile "$APP/Contents/MacOS/ClipPeek" Shared/*.swift Sources/*.swift &
APP_JOB=$!
compile "$HELPER/Contents/MacOS/ClipPeekUpdater" Shared/*.swift Updater/main.swift
wait "$APP_JOB"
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
echo "Built $APP $VERSION (${ARCHS[*]}): sandboxed, with no network permission. Only its update helper can connect."

if [[ "${1:-}" == install ]]; then
    pkill -x ClipPeek || true
    rm -rf "/Applications/$APP"
    ditto "$APP" "/Applications/$APP"
    open "/Applications/$APP"
    echo "Installed and opened."
fi
