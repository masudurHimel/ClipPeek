# ClipPeek

Encrypted clipboard history in the Mac menu bar. Text only, last 30 items, no network, no Accessibility permission.

## Install

    bash build.sh install

Needs macOS 13 or later and Xcode or its command line tools. Quit Clipy first, because both use ⇧⌘V.

## Use

- **⇧⌘V** or the menu bar icon opens the history.
- Click an item, or press **1–9**, to copy it. Then press **⌘V** to paste.
- Hold **Option** to delete a single item.
- **Pause Recording** stops saving new copies.

If macOS asks about pasting from other apps, allow it: System Settings > Privacy & Security > Paste from Other Apps.

## Privacy

- **Network:** the app is sandboxed without a network entitlement, so macOS refuses its connections. `build.sh` fails if that is not true.
- **Storage:** one AES-256-GCM encrypted file in the app's sandbox container, readable only by you. The key is in your login Keychain. If the Keychain refuses access, history stays in memory only.
- **Passwords:** anything marked concealed or transient is skipped, and so is anything copied while a listed password manager is in front. A password copied from an unlisted app or a web page that does not mark it **will** be recorded.
- Encryption protects the file on disk. It does not protect against malware already running as you, which can read the live clipboard anyway.

Verify it yourself:

    codesign -d --entitlements - /Applications/ClipPeek.app
    lsof -nP -i -a -p "$(pgrep -x ClipPeek)"

The first should list only `app-sandbox`; the second should print nothing.

## Rebuilding

A locally signed app gets a new identity on each build, so macOS may ask for Keychain access again. Use `SIGN_ID` (see `build.sh`) to avoid that.

## Remove

Turn off Launch at Login, quit, delete the app, then delete `~/Library/Containers/local.clippeek` and the Keychain item `local.clippeek.history`.
