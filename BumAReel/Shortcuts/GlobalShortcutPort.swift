import AppKit
import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let togglePanel = Self("togglePanel", initial: .init(.r, modifiers: [.control, .option]))
}

/// The system-wide shortcut, kept behind a port so the store's rules run without registering a real hotkey.
@MainActor
protocol GlobalShortcutPort: AnyObject {
    var chord: KeyChord? { get }
    func set(_ chord: KeyChord, keyCode: Int)
    /// Puts back the default.
    func reset()
    func setSuspended(_ suspended: Bool)
}

@MainActor
final class KeyboardShortcutsPort: GlobalShortcutPort {
    private let name = KeyboardShortcuts.Name.togglePanel

    var chord: KeyChord? {
        KeyboardShortcuts.getShortcut(for: name).map(Self.chord(of:))
    }

    func set(_ chord: KeyChord, keyCode: Int) {
        KeyboardShortcuts.setShortcut(.init(.init(rawValue: keyCode), modifiers: chord.modifiers.flags), for: name)
    }

    func reset() {
        KeyboardShortcuts.reset(name)
    }

    func setSuspended(_ suspended: Bool) {
        if suspended { KeyboardShortcuts.disable(name) } else { KeyboardShortcuts.enable(name) }
    }

    private static func chord(of shortcut: KeyboardShortcuts.Shortcut) -> KeyChord {
        let symbols = CharacterSet(charactersIn: "⌃⌥⇧⌘")
        let named = shortcut.description.unicodeScalars.filter { !symbols.contains($0) }
        let key = shortcut.nsMenuItemKeyEquivalent ?? String(String.UnicodeScalarView(named))
        return KeyChord(key == " " ? "space" : key.lowercased(), KeyModifiers(shortcut.modifiers))
    }
}
