# ClipPeek handoff

Written 27 Dec 2026, moving from Claude chat to Claude Code.

## Goal

Replace Clipy with a personal clipboard history app for macOS that makes no network calls. Only history is needed: no snippets, no images, no auto-paste.

## Status

- The code is complete as a first version, but **it has not been built or run on a Mac as far as this handoff knows**. It was written on Linux.
- Not known: whether `build.sh install` has been run, and whether Clipy has been removed. Check both first.

| Checked | How |
|---|---|
| `HistoryStore` (encryption, limits, delete, clear) | 13 checks passed on Linux, with swift-crypto standing in for CryptoKit |
| `App.swift`, `HotKey.swift` | Type-checked in Swift 5 and 6 modes against hand-written stubs, not Apple's SDK |
| `KeychainKey`, `build.sh`, signing, sandbox, shortcut, menu | **Not tested.** Syntax only |

## Do this first

1. `bash test.sh`, then `bash build.sh`. Fix any errors against the real SDK.
2. `bash build.sh install`, with Clipy quit (both use ⇧⌘V).
3. Check by hand:
   - Copied text appears; ⇧⌘V opens the menu at the pointer while another app is in front.
   - 1–9 and clicking copy an item, and ⌘V then pastes it into the app you were using.
   - Holding Option deletes a single item. Pause, Clear and Launch at Login work.
   - With Save History After Quit on, history survives quitting and reopening, which proves Keychain access works in the sandbox. With it off, history is gone and no Keychain prompt appears. If it does not, the menu says "Keychain unavailable".
   - A password copied from a password manager is not recorded.
   - What macOS does about "Paste from Other Apps", and whether allowing it sticks.
4. Confirm the privacy claims:
   - `codesign -d --entitlements - /Applications/ClipPeek.app` lists only `app-sandbox`.
   - `lsof -nP -i -a -p "$(pgrep -x ClipPeek)"` prints nothing.

## Must stay true

- The main app has no network code and no `com.apple.security.network.*` entitlement. `build.sh` fails if one appears.
- Only `Updater/` may use the network: one GET to the GitHub Releases API, on a click or, if turned on, once a day. Automatic checks stay off by default.
- `UpdateService` takes no arguments, so clipboard text cannot reach the helper.
- App Sandbox stays on.
- No Accessibility permission, so no simulated ⌘V. The user pastes.
- No third-party dependencies or telemetry. Updates are never downloaded or installed automatically.
- History is in memory only by default. Saving is opt-in, and the Keychain is not touched until it is turned on.
- History is never written to disk unencrypted. Turning saving off deletes the file.
- Clipboard types are checked before content is read, so concealed and transient items are never read.

## Files

| File | Purpose |
|---|---|
| `Sources/App.swift` | Entry point, clipboard polling (0.5 s), menu, actions |
| `Sources/HistoryStore.swift` | History, AES-GCM file, Keychain key |
| `Sources/HotKey.swift` | ⇧⌘V through Carbon `RegisterEventHotKey` |
| `Sources/UpdateChecker.swift` | Version comparison, daily schedule, call to the helper |
| `Shared/UpdateService.swift` | The interface between the app and the helper |
| `Updater/` | The network helper (XPC service), its plist and entitlements |
| `Tests/main.swift`, `test.sh` | Storage and version checks |
| `build.sh` | Build, sign, verify the sandbox, optional install |
| `Info.plist`, `ClipPeek.entitlements`, `README.md` | Configuration and user guide |

Settings live in code: 30 items, 200 KB per item, text only, macOS 13 or later, bundle ID `local.clippeek`. The list of excluded apps is in `App.swift`.

## Known limits

- Local (ad-hoc) signing changes the app's identity on each build, so macOS may ask for Keychain access again. Set `SIGN_ID` to avoid it.
- The excluded-app check looks at the front app when the poll runs. Copying and switching apps within about half a second can get past it, unless the item is also marked concealed.
- Bundle IDs in the excluded list were written from general knowledge. Check them against the installed apps.
- A password copied from a web page or an app that does not mark it is recorded.

## Why Clipy is being replaced

The installed Clipy 1.4.2 matched the official release file for file, and its signature was valid. It is not malware, and no code was found that uploads clipboard contents. It failed the requirement because:

- Firebase Analytics and Crashlytics are on by default, on top of the update check.
- Items marked concealed are saved by default, and history is stored unencrypted.
- It needs Accessibility control to auto-paste, and it ships with library validation disabled.

## Removing Clipy

Ask before deleting: this is permanent and includes any snippets. Quit Clipy, then remove:

- `/Applications/Clipy.app`
- `~/Library/Application Support/com.clipy-app.Clipy` (the unencrypted history)
- `~/Library/Application Support/Clipy`, `~/Library/Caches/com.clipy-app.Clipy`, `~/Library/HTTPStorages/com.clipy-app.Clipy`, where present
- Its settings: `defaults delete com.clipy-app.Clipy`
- Its entries in Privacy & Security and in Login Items
