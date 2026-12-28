<p align="center"><img src="Assets/AppIcon.svg" width="140" alt="ClipPeek icon: a clipboard with two eyes"></p>
<h1 align="center">ClipPeek</h1>
<p align="center">Private clipboard history for the Mac. The app that reads your clipboard cannot use the network.</p>

Press **⇧⌘V** anywhere and your recent copies open at the pointer:

    History
    1 - 10              ▸   1. git status
    11 - 20             ▸   2. Meeting moved to 3 pm
    21 - 30             ▸   3. https://example.com
    ─────────────────       …
    Clear History
    Pause Recording
    Settings…          ⌘,
    ─────────────────
    Quit ClipPeek      ⌘Q

Choose an item to copy it, then paste with **⌘V** as usual. To have ClipPeek paste it for you, turn on **Paste after choosing** in Settings.

## Principles

1. **No network.** The app has no network code and no network permission, so macOS refuses any connection it tries to make. The one exception is the update check, which lives in a separate helper.
2. **Nothing kept without asking.** History lives in memory and is gone when you quit, unless you turn on saving. Saved history is always encrypted.
3. **As few permissions as possible.** None are needed to start. Only **Paste after choosing**, which is off by default, needs one: macOS lists it under Accessibility. ClipPeek uses it to press ⌘V and has no code that reads other apps or your typing. No Screen Recording, no Full Disk Access.
4. **Nothing from third parties.** No dependencies, analytics, crash reports or accounts.
5. **Small enough to read.** History only: no snippets, no images, no sync.

## Install

Needs macOS 13 or later.

**Download:** get the zip from [Releases](https://github.com/masudurHimel/ClipPeek/releases/latest), move `ClipPeek.app` to `/Applications` and open it. ClipPeek is not notarized by Apple, so macOS blocks the first launch: click **Done**, then **System Settings > Privacy & Security > Open Anyway**.

**Or build it yourself**, with Xcode or its command line tools:

    git clone https://github.com/masudurHimel/ClipPeek.git
    cd ClipPeek
    bash build.sh install

Quit Clipy or any other app that uses ⇧⌘V first, or pick another shortcut in Settings.

## Use

- There is no menu bar or Dock icon. **To reach Settings without the shortcut, open ClipPeek from Applications again.**
- In the first folder, press **1–9** or **0** to copy one of the ten newest items.
- Hold **Option** to turn an item into its delete action.
- **Paste after choosing** needs your permission in **System Settings > Privacy & Security > Accessibility**. After an update, remove ClipPeek from that list and add it again; until then it only copies, and Settings opens at launch to remind you.
- **Pause Recording** ignores new copies until you turn it off, or until ClipPeek restarts.
- If macOS asks about pasting from other apps, allow it: **System Settings > Privacy & Security > Paste from Other Apps**.

## Settings

<p>
<img src="docs/settings-general.png" width="410" alt="General: launch at login, history limit, save history after quit, ask before clearing">
<img src="docs/settings-menu.png" width="410" alt="Menu: items per folder, displayed text length, numbering">
<img src="docs/settings-exclude.png" width="410" alt="Exclude: apps that are never recorded">
</p>

| Tab | What it holds | Default |
|---|---|---|
| General | Launch at login | Off |
| | Paste after choosing | Off |
| | History limit, up to 500 items | 30 |
| | Save history after quit | Off |
| | Ask before clearing history | On |
| Menu | Items per folder | 10 |
| | Maximum displayed text length | 40 characters |
| | Mark menu items with numbers | On |
| Shortcuts | The shortcut that opens the history | ⇧⌘V |
| Exclude | Apps that are never recorded | Common password managers |
| Updates | Check now, or automatically once a day | Automatic is off |

## Privacy in detail

- **Update check:** `ClipPeekUpdater` makes one request to the GitHub Releases API, when you click the button or once a day if you turn that on. The app cannot pass it any data: the call between them takes no arguments. GitHub sees your IP address, as with any visit. Nothing is downloaded or installed for you.
- **Saved history:** one AES-256-GCM encrypted file in the app's sandbox container, readable only by you, with the key in your login Keychain. Turning saving off deletes the file. If the Keychain refuses access, nothing is saved.
- **Passwords:** items marked concealed or transient are never read, and nothing is recorded while an excluded app is in front. A password copied from an app or web page that does neither **will** be recorded.
- **Limits:** the clipboard is checked twice a second, so copying and switching apps very quickly can get past the excluded list. Encryption does not protect against malware already running as you, which can read the clipboard anyway.

Check the network claim yourself:

    codesign -d --entitlements - /Applications/ClipPeek.app
    lsof -nP -i -a -p "$(pgrep -x ClipPeek)"

The first should list only `app-sandbox`. The second should print nothing, even during an update check.

## Develop

    bash test.sh              # storage, version, menu and shortcut checks
    bash build.sh             # build, sign and verify the sandbox
    bash build.sh install     # also copy to /Applications and open it
    bash build.sh universal   # Apple silicon and Intel, as released

A locally signed app gets a new identity on each build, so with saving on, macOS may ask for Keychain access again, and permission to paste has to be given again. Set `SIGN_ID` (see `build.sh`) to avoid that.

**To release:** raise `CFBundleShortVersionString` in `Info.plist`, add a matching section to `CHANGELOG.md`, and merge to `master`. GitHub Actions builds and publishes it.

[HANDOFF.md](HANDOFF.md) describes the code and the rules a change must not break.

## Remove

Turn off Launch at login, quit, and delete the app. Then delete `~/Library/Containers/local.clippeek`, `~/Library/Containers/local.clippeek.updater` and the Keychain item `local.clippeek.history`.

## License

[MIT](LICENSE)
