import AppKit
import Carbon.HIToolbox

struct Shortcut: Codable, Equatable {
    let keyCode: Int
    /// Carbon modifier flags, as RegisterEventHotKey expects them.
    let modifiers: Int
    let label: String

    static let standard = Shortcut(keyCode: kVK_ANSI_V, modifiers: cmdKey | shiftKey, label: "⇧⌘V")

    init(keyCode: Int, modifiers: Int, label: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.label = label
    }

    init(event: NSEvent) {
        let flags = event.modifierFlags
        var modifiers = 0
        if flags.contains(.control) { modifiers |= controlKey }
        if flags.contains(.option) { modifiers |= optionKey }
        if flags.contains(.shift) { modifiers |= shiftKey }
        if flags.contains(.command) { modifiers |= cmdKey }
        let keyCode = Int(event.keyCode)
        let key = Self.keyNames[keyCode] ?? event.characters(byApplyingModifiers: [])?.uppercased() ?? "?"
        self.init(keyCode: keyCode, modifiers: modifiers, label: Self.symbols(modifiers) + key)
    }

    /// Why this shortcut cannot be used, or nil if it can.
    static func problem(keyCode: Int, modifiers: Int) -> String? {
        if modifiers & (cmdKey | optionKey | controlKey) == 0 {
            return "Include ⌘, ⌥ or ⌃ in the shortcut."
        }
        if modifiers == cmdKey, everydayKeys.contains(keyCode) {
            return "That one is used by every app. Try adding ⇧ or ⌥."
        }
        return nil
    }

    static func symbols(_ modifiers: Int) -> String {
        [(controlKey, "⌃"), (optionKey, "⌥"), (shiftKey, "⇧"), (cmdKey, "⌘")]
            .filter { modifiers & $0.0 != 0 }.map(\.1).joined()
    }

    /// With ⌘ alone these are copy, paste, cut, undo, select all, save, close and quit.
    private static let everydayKeys: Set<Int> = [
        kVK_ANSI_C, kVK_ANSI_V, kVK_ANSI_X, kVK_ANSI_Z, kVK_ANSI_A, kVK_ANSI_S, kVK_ANSI_W, kVK_ANSI_Q
    ]

    private static let keyNames: [Int: String] = [
        kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
        kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12"
    ]
}
