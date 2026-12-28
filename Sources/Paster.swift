import AppKit
import Carbon.HIToolbox

/// Presses ⌘V in the front app. Used only when "Paste after choosing" is on.
/// It asks macOS only to send key presses; no Accessibility API that reads other apps is used.
enum Paster {
    static let settingsPage = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!

    static var isAllowed: Bool { CGPreflightPostEventAccess() }

    /// Shows the macOS permission prompt if it has not been answered yet.
    static func requestAccess() {
        _ = CGRequestPostEventAccess()
    }

    static func pressPaste() {
        for event in pasteKeys() { event.post(tap: .cghidEventTap) }
    }

    /// ⌘V down, then up.
    static func pasteKeys() -> [CGEvent] {
        [true, false].compactMap { isDown in
            let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: isDown)
            event?.flags = .maskCommand // only ⌘, whatever else is still held down
            return event
        }
    }
}
