# ClipPeek handoff

A personal clipboard history app for macOS that replaces Clipy and makes no network calls beyond an optional update check. Only text history: no snippets, no images.

## Must stay true

- The main app has no network code and no `com.apple.security.network.*` entitlement. `build.sh` fails if one appears.
- Only `Updater/` may use the network: one GET to the GitHub Releases API, on a click or, if turned on, once a day. Automatic checks stay off by default.
- `UpdateService` takes no arguments, so clipboard text cannot reach the helper.
- App Sandbox stays on.
- ⌘V is never registered as a shortcut. The popup opens only with its own shortcut.
- Pressing ⌘V for the user is opt-in and off by default. Until it is turned on, no permission is requested. Only `Paster.swift` sends key presses, only ⌘V, and only after an item is chosen. No API that reads other apps or the keyboard may be used.
- No third-party dependencies or telemetry. Updates are never downloaded or installed automatically.
- History is in memory only by default. Saving is opt-in, and the Keychain is not touched until it is turned on.
- History is never written to disk unencrypted. Turning saving off deletes the file.
- Clipboard types are checked before content is read, so concealed and transient items are never read.

## Files

| File | Purpose |
|---|---|
| `Sources/App.swift` | Entry point; opens Settings on first launch and on reopen |
| `Sources/AppModel.swift` | Settings, clipboard polling (0.5 s), and every action |
| `Sources/PopupMenu.swift` | The history popup |
| `Sources/SettingsWindow.swift` | The Settings window and its five tabs |
| `Sources/MenuLayout.swift` | Folder ranges and menu titles |
| `Sources/Shortcut.swift`, `Sources/HotKey.swift` | Shortcut rules and labels; registration through Carbon `RegisterEventHotKey` |
| `Sources/Paster.swift` | The optional ⌘V press and its permission |
| `Sources/HistoryStore.swift` | History, AES-GCM file, Keychain key |
| `Sources/UpdateChecker.swift` | Version comparison, daily schedule, call to the helper |
| `Shared/UpdateService.swift` | The interface between the app and the helper |
| `Updater/` | The network helper (XPC service), its plist and entitlements |
| `Tests/main.swift`, `test.sh` | Checks for everything that does not need a screen |
| `Assets/` | Icon source, `AppIcon.icns`, and the script that redraws it |
| `build.sh`, `.github/` | Build, sign and verify; checks on pull requests; release from `master` |
| `Info.plist` | Configuration, and the only place the version is set |

## Known limits

- Local (ad-hoc) signing changes the app's identity on each build, so macOS may ask for Keychain access again. Set `SIGN_ID` to avoid it.
- For the same reason, permission to paste is lost with each new build or release: remove ClipPeek from the Accessibility list and add it again.
- Pasting presses the key in the V position of a US keyboard, so it does not work with layouts that move V, such as Dvorak.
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
