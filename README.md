# ClipPeek

Private clipboard history in the Mac menu bar. Text only, last 30 items, no Accessibility permission. The app has no network access; an optional update check runs in a separate helper.

## Install

    bash build.sh install

Needs macOS 13 or later and Xcode or its command line tools. Quit Clipy first, because both use ⇧⌘V.

## Use

- **⇧⌘V** or the menu bar icon opens the history.
- Click an item, or press **1–9**, to copy it. Then press **⌘V** to paste.
- Hold **Option** to delete a single item.
- **Save History After Quit** keeps the list across restarts. It is off by default; turning it on asks for Keychain access. Turning it off deletes the saved file.
- **Pause Recording** stops saving new copies.
- **Check for Updates…** asks GitHub for the latest release now. **Check for Updates Automatically** does it once a day; it is off by default. Nothing is downloaded or installed for you.

If macOS asks about pasting from other apps, allow it: System Settings > Privacy & Security > Paste from Other Apps.

## Privacy

- **Network:** the app that reads your clipboard is sandboxed without a network entitlement, so macOS refuses its connections. `build.sh` fails if that is not true.
- **Update check:** a separate helper, `ClipPeekUpdater`, makes one request to the GitHub Releases API, only when you click the button or turn on automatic checks. The app cannot pass it any data: the call between them takes no arguments. GitHub sees your IP address, as with any visit.
- **Storage:** history stays in memory and is gone when you quit, unless you turn on **Save History After Quit**. It is then kept in one AES-256-GCM encrypted file in the app's sandbox container, readable only by you, with the key in your login Keychain. If the Keychain refuses access, nothing is saved.
- **Passwords:** anything marked concealed or transient is skipped, and so is anything copied while a listed password manager is in front. A password copied from an unlisted app or a web page that does not mark it **will** be recorded.
- Encryption protects the file on disk. It does not protect against malware already running as you, which can read the live clipboard anyway.

Verify it yourself:

    codesign -d --entitlements - /Applications/ClipPeek.app
    lsof -nP -i -a -p "$(pgrep -x ClipPeek)"

The first should list only `app-sandbox`; the second should print nothing, even during an update check.

## Rebuilding

A locally signed app gets a new identity on each build, so with saving turned on, macOS may ask for Keychain access again. Use `SIGN_ID` (see `build.sh`) to avoid that.

## Remove

Turn off Launch at Login, quit, delete the app, then delete `~/Library/Containers/local.clippeek` and the Keychain item `local.clippeek.history`.
