import AppKit
import Sparkle

@MainActor
final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let onToggle: (NSScreen) -> Void
    private let updaterController: SPUStandardUpdaterController
    private let settings: SettingsWindowController

    init(updaterController: SPUStandardUpdaterController, onToggle: @escaping (NSScreen) -> Void) {
        self.updaterController = updaterController
        settings = SettingsWindowController(updater: updaterController.updater)
        self.onToggle = onToggle
        super.init()
        guard let button = statusItem.button else { return }
        let image = NSImage(named: "MenuBarIcon")
        image?.isTemplate = true
        image?.size = NSSize(width: 18, height: 18)
        image?.accessibilityDescription = "Bum a Reel"
        button.image = image
        button.target = self
        button.action = #selector(handleClick)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    @objc private func handleClick() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showMenu()
        } else if let screen = statusItem.button?.window?.screen ?? NSScreen.main {
            onToggle(screen)
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",").target = self
        menu.addItem(
            withTitle: "Check for Updates…",
            action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)),
            keyEquivalent: ""
        ).target = updaterController
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Bum a Reel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc func openSettings() {
        settings.show()
    }
}
