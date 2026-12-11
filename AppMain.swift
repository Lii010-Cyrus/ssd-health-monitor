import AppKit
import Foundation
import SwiftUI

@main
struct SSDHealthApp {
    @MainActor
    static func main() {
        let option = CommandLine.arguments.dropFirst().first
        if option == "--json" || option == "--storage-json" {
            do {
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .iso8601
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let report = try SSDReport.read()
                let data = if option == "--storage-json" {
                    try encoder.encode(StorageReport.read(disk: report.disk))
                } else {
                    try encoder.encode(report)
                }
                print(String(decoding: data, as: UTF8.self))
            } catch {
                let lines = [error.localizedDescription, (error as? SSDQueryError)?.failureReason]
                    .compactMap { $0 }
                FileHandle.standardError.write(Data((lines.joined(separator: "\n") + "\n").utf8))
                exit(EXIT_FAILURE)
            }
            return
        }

        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
private final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = HealthModel()
    private let language = LanguageSelection()
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        let frame = NSRect(x: 0, y: 0, width: 790, height: 650)
        let window = NSWindow(contentRect: frame,
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.title = AppLocalization.text("app.name")
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = .windowBackgroundColor
        window.contentMinSize = NSSize(width: 600, height: 480)
        renderView(in: window)
        if !window.setFrameUsingName("SSDHealthOverviewWindow") { window.center() }
        window.setFrameAutosaveName("SSDHealthOverviewWindow")
        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
        model.refresh()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if window?.isMiniaturized == true { window?.deminiaturize(nil) }
        window?.makeKeyAndOrderFront(nil)
        return true
    }

    @objc private func refresh() { model.refresh() }

    @objc private func selectLanguage(_ sender: NSMenuItem) {
        guard let identifier = sender.representedObject as? String,
              let selected = AppLanguage(rawValue: identifier) else { return }
        language.select(selected)
        buildMenu()
        if let window { renderView(in: window) }
    }

    private func renderView(in window: NSWindow) {
        window.contentView = NSHostingView(
            rootView: HealthView(model: model).environment(\.locale, language.locale)
        )
    }

    private func buildMenu() {
        let bar = NSMenu()
        NSApplication.shared.mainMenu = bar

        func menu(_ name: String) -> NSMenu {
            let item = NSMenuItem(title: name, action: nil, keyEquivalent: "")
            let submenu = NSMenu(title: name)
            item.submenu = submenu
            bar.addItem(item)
            return submenu
        }

        let app = menu(AppLocalization.text("app.name"))
        app.addItem(withTitle: AppLocalization.format("menu.about", AppLocalization.text("app.name")), action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        let languagesItem = NSMenuItem(title: AppLocalization.text("menu.language"), action: nil, keyEquivalent: "")
        let languages = NSMenu(title: AppLocalization.text("menu.language"))
        for language in AppLanguage.allCases {
            let item = NSMenuItem(title: AppLocalization.text(language.titleKey), action: #selector(selectLanguage(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = language.rawValue
            item.state = self.language.identifier == language.rawValue ? .on : .off
            languages.addItem(item)
        }
        languagesItem.submenu = languages
        app.addItem(languagesItem)
        app.addItem(.separator())
        app.addItem(withTitle: AppLocalization.format("menu.hideApp", AppLocalization.text("app.name")), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: AppLocalization.text("menu.hideOthers"), action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
            .keyEquivalentModifierMask = [.command, .option]
        app.addItem(.separator())
        app.addItem(withTitle: AppLocalization.format("menu.quitApp", AppLocalization.text("app.name")), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let file = menu(AppLocalization.text("menu.file"))
        file.addItem(withTitle: AppLocalization.text("action.refresh"), action: #selector(refresh), keyEquivalent: "r").target = self
        file.addItem(.separator())
        file.addItem(withTitle: AppLocalization.text("menu.closeWindow"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")

        let edit = menu(AppLocalization.text("menu.edit"))
        edit.addItem(withTitle: AppLocalization.text("menu.copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: AppLocalization.text("menu.selectAll"), action: #selector(NSResponder.selectAll(_:)), keyEquivalent: "a")

        let windows = menu(AppLocalization.text("menu.window"))
        NSApplication.shared.windowsMenu = windows
        windows.addItem(withTitle: AppLocalization.text("menu.minimize"), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windows.addItem(withTitle: AppLocalization.text("menu.zoom"), action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
    }
}
