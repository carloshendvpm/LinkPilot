import AppKit
import SwiftUI
import LinkPilotCore

@main
struct LinkPilotApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene { Settings { EmptyView() } }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let model = AppModel()
    private var dashboard: NSWindow?
    private var picker: NSWindow?
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        model.showDashboard = { [weak self] in self?.openDashboard() }
        model.showPicker = { [weak self] in self?.openPicker() }
        let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = NSImage(systemSymbolName: "arrow.triangle.branch", accessibilityDescription: "LinkPilot")
        let menu = NSMenu()
        for (title, action, key) in [
            (String(localized: "Open LinkPilot"), #selector(showMain), ""),
            (String(localized: "Open Copied Link…"), #selector(openCopied), ""),
            (String(localized: "Refresh Profiles"), #selector(reloadProfiles), "")
        ] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
            item.target = self; menu.addItem(item)
        }
        menu.addItem(.separator())
        let quit = NSMenuItem(title: String(localized: "Quit LinkPilot"), action: #selector(terminate), keyEquivalent: "q")
        quit.target = self; menu.addItem(quit)
        status.menu = menu; statusItem = status
        // URL events may arrive before applicationDidFinishLaunching.
        if !model.pending.isEmpty { openPicker() }
        else { openDashboard() }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            if url.isFileURL { model.openHTMLDocument(url) }
            else { model.receive(url) }
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        if !model.isSettingDefault { model.refreshDefaultStatus() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openDashboard(); return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    @objc private func showMain() { openDashboard() }
    @objc private func openCopied() { model.openClipboard() }
    @objc private func reloadProfiles() { model.refreshProfiles() }
    @objc private func terminate() { NSApp.terminate(nil) }

    private func openDashboard() {
        if dashboard == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 930, height: 740),
                                  styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            window.title = "LinkPilot"
            window.titlebarAppearsTransparent = true
            window.minSize = NSSize(width: 800, height: 590)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: DashboardView(model: model))
            window.center()
            dashboard = window
        }
        model.refreshDefaultStatus()
        dashboard?.makeKeyAndOrderFront(nil)
        dashboard?.makeFirstResponder(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func openPicker() {
        if picker == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 530, height: 480),
                                  styleMask: [.titled, .closable], backing: .buffered, defer: false)
            window.title = String(localized: "Which profile should open this?")
            window.titlebarAppearsTransparent = true
            window.isReleasedWhenClosed = false
            window.level = .floating
            window.delegate = self
            window.contentView = NSHostingView(rootView: ProfilePickerView(model: model, close: { [weak self] in self?.picker?.orderOut(nil) }))
            window.center()
            picker = window
        }
        picker?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if sender === picker {
            guard !model.isOpening else { return false }
            model.dismissPending()
            if !model.pending.isEmpty { return false }
        }
        return true
    }
}
