import SwiftUI

enum SettingsPane: String, CaseIterable {
    case general = "General", menu = "Menu", shortcuts = "Shortcuts", exclude = "Exclude", updates = "Updates"

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .menu: "filemenu.and.selection"
        case .shortcuts: "keyboard"
        case .exclude: "nosign"
        case .updates: "arrow.triangle.2.circlepath"
        }
    }

    @MainActor @ViewBuilder
    func content(_ model: AppModel) -> some View {
        switch self {
        case .general: GeneralPane(model: model)
        case .menu: MenuPane(model: model)
        case .shortcuts: ShortcutsPane(model: model)
        case .exclude: ExcludePane(model: model)
        case .updates: UpdatesPane(model: model)
        }
    }
}

@MainActor
final class SettingsWindow: NSObject, NSWindowDelegate {
    private let model: AppModel
    private let tabs = SettingsTabs()
    private lazy var window: NSWindow = {
        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        // Open on the desktop in use, also over a full-screen app, instead of switching to where it was last.
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.delegate = self
        window.center()
        return window
    }()

    init(model: AppModel) {
        self.model = model
        super.init()
        tabs.tabStyle = .toolbar
        for pane in SettingsPane.allCases {
            let host = NSHostingController(rootView: AnyView(
                pane.content(model)
                    .formStyle(.grouped)
                    .scrollContentBackground(.hidden)
                    .frame(width: 520)
                    .fixedSize(horizontal: false, vertical: true)
                    .background(Glass().ignoresSafeArea())
            ))
            host.sizingOptions = .preferredContentSize
            host.title = pane.rawValue
            let item = NSTabViewItem(viewController: host)
            item.label = pane.rawValue
            item.image = NSImage(systemSymbolName: pane.symbol, accessibilityDescription: nil)
            tabs.addTabViewItem(item)
        }
    }

    func show(_ pane: SettingsPane? = nil) {
        if let pane, let index = SettingsPane.allCases.firstIndex(of: pane) { tabs.selectedTabViewItemIndex = index }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        // macOS may refuse to activate the app; the window must still not open behind others.
        window.orderFrontRegardless()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        model.refreshPasteAccess()
    }

    func windowDidResignKey(_ notification: Notification) {
        model.stopRecordingShortcut()
    }
}

/// Toolbar tabs whose window follows the size of the selected pane.
final class SettingsTabs: NSTabViewController {
    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        guard let window = view.window, let pane = tabViewItem?.viewController?.view else { return }
        window.title = tabViewItem?.label ?? ""
        let size = window.frameRect(forContentRect: NSRect(origin: .zero, size: pane.fittingSize)).size
        let top = window.frame.maxY
        window.setFrame(NSRect(x: window.frame.minX, y: top - size.height, width: size.width, height: size.height),
                        display: true, animate: true)
    }
}

/// Translucent window background that lets the desktop show through.
private struct Glass: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

private struct NumberRow: View {
    let title: String
    var note: String?
    let unit: String
    let value: Int
    let range: ClosedRange<Int>
    let set: (Int) -> Void

    var body: some View {
        LabeledContent {
            HStack(spacing: 6) {
                TextField(title, value: Binding(get: { value }, set: set), format: .number.grouping(.never))
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 60)
                Stepper(title, value: Binding(get: { value }, set: set), in: range).labelsHidden()
                Text(unit).foregroundStyle(.secondary)
            }
        } label: {
            Text(title)
            if let note { Text(note) }
        }
    }
}

private struct GeneralPane: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Form {
            Toggle("Launch at login", isOn: Binding(get: { model.launchesAtLogin }, set: model.setLaunchAtLogin))
            Toggle(isOn: Binding(get: { model.pastesAfterChoosing }, set: model.setPasting)) {
                Text("Paste after choosing")
                Text("Presses ⌘V for you. macOS asks you to allow this under Accessibility.")
            }
            if model.pastesAfterChoosing, !model.isPasteAllowed {
                LabeledContent {
                    Button("Open System Settings", action: model.openPasteSettings)
                } label: {
                    Text("Not allowed yet")
                    Text("Until then, choosing only copies. If ClipPeek is already on in the list, remove it and add it again.")
                }
            }
            NumberRow(title: "History limit", unit: "items", value: model.historyLimit,
                      range: AppModel.historyLimits, set: model.setHistoryLimit)
            Toggle(isOn: Binding(get: { model.isSaving }, set: model.setSaving)) {
                Text("Save history after quit")
                Text("Kept in an encrypted file. Turning this on asks for Keychain access; turning it off deletes the file.")
            }
            Toggle("Ask before clearing history", isOn: $model.asksBeforeClearing)
        }
    }
}

private struct MenuPane: View {
    @ObservedObject var model: AppModel

    private var example: String {
        let titles = MenuLayout.folders(count: model.folderSize * 3, size: model.folderSize).map(MenuLayout.folderTitle)
        return "History is grouped as \(titles.joined(separator: ", ")) and so on."
    }

    var body: some View {
        Form {
            NumberRow(title: "Items per folder", note: example, unit: "items", value: model.folderSize,
                      range: AppModel.folderSizes, set: model.setFolderSize)
            NumberRow(title: "Maximum displayed text length", unit: "characters", value: model.titleLength,
                      range: AppModel.titleLengths, set: model.setTitleLength)
            Toggle("Mark menu items with numbers", isOn: $model.numbersItems)
        }
    }
}

private struct ShortcutsPane: View {
    @ObservedObject var model: AppModel

    private var note: String {
        model.shortcutProblem
            ?? (model.isRecordingShortcut ? "Press the new keys, or Esc to cancel." : "Click the shortcut to change it.")
    }

    var body: some View {
        Form {
            LabeledContent {
                Button(model.isRecordingShortcut ? "Type shortcut…" : model.shortcut.label, action: model.startRecordingShortcut)
                    .controlSize(.large)
                    .accessibilityLabel("Change shortcut, now \(model.shortcut.label)")
            } label: {
                Text("Open history")
                Text(note)
            }
            LabeledContent {
                Button("Reset to \(Shortcut.standard.label)", action: model.resetShortcut)
                    .disabled(model.shortcut == .standard && model.shortcutProblem == nil)
            } label: {
                Text("Shortcut not working?")
                Text("Open ClipPeek from Applications to get back to Settings.")
            }
        }
    }
}

private struct ExcludePane: View {
    @ObservedObject var model: AppModel

    /// Known names, for password managers that are not installed.
    private static let names = [
        "com.apple.Passwords": "Passwords", "com.apple.keychainaccess": "Keychain Access",
        "com.1password.1password": "1Password", "com.agilebits.onepassword7": "1Password 7",
        "com.bitwarden.desktop": "Bitwarden", "org.keepassxc.keepassxc": "KeePassXC"
    ]

    private static func name(_ bundleID: String) -> String {
        if let name = names[bundleID] { return name }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        return url.deletingPathExtension().lastPathComponent
    }

    private var candidates: [(id: String, name: String)] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app in app.bundleIdentifier.map { (id: $0, name: app.localizedName ?? $0) } }
            .filter { !model.excludedApps.contains($0.id) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        Form {
            Section("Nothing is recorded while one of these apps is in front.") {
                ForEach(model.excludedApps, id: \.self) { bundleID in
                    LabeledContent(Self.name(bundleID)) {
                        Button("Remove") { model.include(bundleID) }
                            .accessibilityLabel("Remove \(Self.name(bundleID))")
                    }
                }
                Menu("Add an open app") {
                    ForEach(candidates, id: \.id) { app in
                        Button(app.name) { model.exclude(app.id) }
                    }
                }
                .fixedSize()
            }
        }
    }
}

private struct UpdatesPane: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Form {
            LabeledContent {
                if model.availableUpdate != nil {
                    Button("Open releases page", action: model.openReleasesPage).buttonStyle(.borderedProminent)
                } else {
                    Button("Check for updates", action: model.checkForUpdates).disabled(model.isCheckingForUpdates)
                }
            } label: {
                Text("ClipPeek \(UpdateChecker.currentVersion)")
                Text(model.updateStatus.isEmpty ? "Not checked since ClipPeek started." : model.updateStatus)
            }
            Toggle(isOn: $model.checksAutomatically) {
                Text("Check for updates automatically")
                Text("Once a day. Nothing is downloaded or installed for you.")
            }
            Text("This is the only time ClipPeek uses the network. A separate helper asks GitHub for the latest version and never sees your clipboard.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
}
