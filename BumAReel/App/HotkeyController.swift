import AppKit
import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let togglePanel = Self("togglePanel", initial: .init(.r, modifiers: [.control, .option]))
}

@MainActor
final class HotkeyController {
    init(onToggle: @escaping (NSScreen) -> Void) {
        KeyboardShortcuts.onKeyUp(for: .togglePanel) {
            guard let screen = Self.screenUnderMouse() else { return }
            onToggle(screen)
        }
    }

    private static func screenUnderMouse() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
    }
}
