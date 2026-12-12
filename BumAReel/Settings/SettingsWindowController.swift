import AppKit
import SwiftUI

/// SwiftUI's `Settings` scene does not open from an accessory app, so the window is hosted directly.
@MainActor
final class SettingsWindowController {
    private lazy var window: NSWindow = {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
        window.title = "Bum a Reel Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }()

    func show() {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }
}
