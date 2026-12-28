import AppKit

/// The history popup: folders of items, then the actions.
@MainActor
final class PopupMenu: NSObject {
    private let model: AppModel
    private let openSettings: () -> Void
    private var isOpen = false

    init(model: AppModel, openSettings: @escaping () -> Void) {
        self.model = model
        self.openSettings = openSettings
    }

    func showAtPointer() {
        guard !isOpen else { return }
        isOpen = true
        defer { isOpen = false }
        model.checkClipboard()
        model.refreshPasteAccess()
        makeMenu().popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        add(to: menu, model.items.isEmpty ? "No History Yet" : "History", action: nil)
        for range in MenuLayout.folders(count: model.items.count, size: model.folderSize) {
            let folder = NSMenuItem(title: MenuLayout.folderTitle(range), action: nil, keyEquivalent: "")
            folder.image = NSImage(systemSymbolName: "folder", accessibilityDescription: nil)
            folder.submenu = makeFolder(range)
            menu.addItem(folder)
        }

        menu.addItem(.separator())
        if model.isKeychainBlocked {
            add(to: menu, "Keychain Unavailable: History Is Not Saved", action: nil)
        }
        if model.pastesAfterChoosing, !model.isPasteAllowed {
            add(to: menu, "Allow Pasting in System Settings…", action: #selector(openPasteSettings))
        }
        if let version = model.availableUpdate {
            add(to: menu, "Update Available: \(version)…", action: #selector(openReleasesPage))
        }
        add(to: menu, "Clear History", action: #selector(clearHistory)).isEnabled = !model.items.isEmpty
        add(to: menu, "Pause Recording", action: #selector(togglePause)).state = model.isPaused ? .on : .off
        add(to: menu, "Settings…", action: #selector(showSettings), key: ",", modifiers: .command)
        menu.addItem(.separator())
        add(to: menu, "Quit ClipPeek", action: #selector(quit), key: "q", modifiers: .command)
        return menu
    }

    private func makeFolder(_ range: Range<Int>) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        for index in range {
            let text = model.items[index]
            let number = model.numbersItems ? index - range.lowerBound + 1 : nil
            let title = MenuLayout.itemTitle(text, number: number, maxLength: model.titleLength)
            let key = index < 10 ? String((index + 1) % 10) : ""

            let copy = add(to: menu, title, action: #selector(copyItem(_:)), key: key)
            copy.representedObject = text
            copy.toolTip = String(text.prefix(500))
            // Hold Option to turn an entry into its delete action.
            let delete = add(to: menu, "Delete: " + title, action: #selector(deleteItem(_:)), key: key, modifiers: .option)
            delete.representedObject = text
            delete.isAlternate = true
        }
        return menu
    }

    @discardableResult
    private func add(to menu: NSMenu, _ title: String, action: Selector?, key: String = "", modifiers: NSEvent.ModifierFlags = []) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        item.target = self
        item.isEnabled = action != nil
        menu.addItem(item)
        return item
    }

    @objc private func copyItem(_ sender: NSMenuItem) {
        if let text = sender.representedObject as? String { model.choose(text) }
    }

    @objc private func deleteItem(_ sender: NSMenuItem) {
        if let text = sender.representedObject as? String { model.delete(text) }
    }

    @objc private func clearHistory() { model.clearHistory() }
    @objc private func togglePause() { model.togglePause() }
    @objc private func openPasteSettings() { model.openPasteSettings() }
    @objc private func openReleasesPage() { model.openReleasesPage() }
    @objc private func showSettings() { openSettings() }
    @objc private func quit() { NSApp.terminate(nil) }
}
