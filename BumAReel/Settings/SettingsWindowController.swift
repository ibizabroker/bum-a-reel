import AppKit
import Sparkle
import SwiftUI

/// SwiftUI's `Settings` scene does not open from an accessory app, so the window is hosted directly.
@MainActor
final class SettingsWindowController {
    private let updater: SPUUpdater

    init(updater: SPUUpdater) {
        self.updater = updater
    }

    private lazy var window: NSWindow = {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(updater: updater)))
        window.title = "Bum a Reel Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }()

    func show() {
        // The window outlives each opening, so a login or logout since the last one needs a fresh read.
        ReelSource.all.forEach { ReelController.shared(for: $0).refreshLoginState() }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }
}
