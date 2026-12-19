import AppKit

struct KeyModifiers: OptionSet, Hashable, Sendable {
    let rawValue: UInt8

    init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    static let control = KeyModifiers(rawValue: 1)
    static let option = KeyModifiers(rawValue: 2)
    static let shift = KeyModifiers(rawValue: 4)
    static let command = KeyModifiers(rawValue: 8)

    /// Held, these stop a key from being typed text, so a shortcut that is active in every text field needs one.
    static let nonTyping: KeyModifiers = [.control, .option, .command]

    /// In the order macOS prints them.
    private static let all: [(modifier: KeyModifiers, name: String, symbol: String, flag: NSEvent.ModifierFlags)] = [
        (.control, "control", "⌃", .control), (.option, "option", "⌥", .option),
        (.shift, "shift", "⇧", .shift), (.command, "command", "⌘", .command),
    ]

    init(_ flags: NSEvent.ModifierFlags) {
        self = Self.all.reduce(into: []) { if flags.contains($1.flag) { $0.insert($1.modifier) } }
    }

    var flags: NSEvent.ModifierFlags {
        Self.all.reduce(into: []) { if contains($1.modifier) { $0.insert($1.flag) } }
    }

    var symbols: String {
        Self.all.filter { contains($0.modifier) }.map(\.symbol).joined()
    }
}

extension KeyModifiers: Codable {
    init(from decoder: any Decoder) throws {
        var container = try decoder.unkeyedContainer()
        var result: KeyModifiers = []
        while !container.isAtEnd {
            let name = try container.decode(String.self)
            guard let entry = Self.all.first(where: { $0.name == name }) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown modifier \(name)")
            }
            result.insert(entry.modifier)
        }
        self = result
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()
        for entry in Self.all where contains(entry.modifier) { try container.encode(entry.name) }
    }
}

/// A key with the modifiers held, named by the character it types on the user's layout.
/// Characters, not key codes, so the J shown in Settings is the J on the user's keys. The page reports
/// the same character, which is what lets the feed match without asking the app.
struct KeyChord: Hashable, Codable, Sendable {
    /// A lower case character, or `space`, `escape` or an arrow's name.
    var key: String
    var modifiers: KeyModifiers

    init(_ key: String, _ modifiers: KeyModifiers = []) {
        self.key = key
        self.modifiers = modifiers
    }

    var isArrow: Bool { Self.arrows.keys.contains(key) }

    var display: String {
        modifiers.symbols + (Self.arrows[key] ?? (key == "escape" ? "Esc" : key.capitalized))
    }

    private static let arrows = ["arrowup": "↑", "arrowdown": "↓", "arrowleft": "←", "arrowright": "→"]
    private static let namedKeys: [UInt16: String] = [
        49: "space", 53: "escape", 123: "arrowleft", 124: "arrowright", 125: "arrowdown", 126: "arrowup",
    ]

    /// The chord a key press types, or nil for a key with no character to name, such as Tab, Return or F1.
    init?(event: NSEvent) {
        let modifiers = KeyModifiers(event.modifierFlags)
        if let named = Self.namedKeys[event.keyCode] {
            self.init(named, modifiers)
            return
        }
        guard let typed = event.charactersIgnoringModifiers, typed.count == 1,
              let scalar = typed.unicodeScalars.first,
              !CharacterSet.controlCharacters.contains(scalar), !(0xF700...0xF8FF).contains(scalar.value)
        else { return nil }
        self.init(typed.lowercased(), modifiers)
    }
}
