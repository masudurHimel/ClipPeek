import AppKit

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    // NSApplication holds its delegate weakly, so keep it here.
    private static let instance = AppDelegate()

    static func main() {
        let app = NSApplication.shared
        app.delegate = instance
        app.setActivationPolicy(.accessory)
        app.run()
    }

    private lazy var model = AppModel()
    private lazy var settings = SettingsWindow(model: model)
    private lazy var popup = PopupMenu(model: model) { [weak self] in self?.settings.show() }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = Self.makeMainMenu()
        model.onShortcut = { [weak self] in self?.popup.showAtPointer() }
        model.start()

        // There is no menu bar or Dock icon, so show the window when it is needed to get started.
        if model.shortcutProblem != nil || !UserDefaults.standard.bool(forKey: "hasLaunched") {
            settings.show(.shortcuts)
        } else if model.pastesAfterChoosing, !model.isPasteAllowed {
            settings.show(.general) // a new version loses the permission to paste
        }
        UserDefaults.standard.set(true, forKey: "hasLaunched")
    }

    /// Opening ClipPeek again from Applications is the way back when the shortcut does not work.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        settings.show()
        return false
    }

    /// Never visible, but it makes ⌘W and the editing keys work in the Settings window.
    private static func makeMainMenu() -> NSMenu {
        let menu = NSMenu()
        let entries: [(String, Selector, String)] = [
            ("Close", #selector(NSWindow.performClose(_:)), "w"),
            ("Cut", #selector(NSText.cut(_:)), "x"),
            ("Copy", #selector(NSText.copy(_:)), "c"),
            ("Paste", #selector(NSText.paste(_:)), "v"),
            ("Select All", #selector(NSText.selectAll(_:)), "a")
        ]
        let edit = NSMenu()
        for (title, action, key) in entries { edit.addItem(withTitle: title, action: action, keyEquivalent: key) }
        menu.addItem(NSMenuItem())
        menu.addItem(withTitle: "Edit", action: nil, keyEquivalent: "").submenu = edit
        return menu
    }
}
