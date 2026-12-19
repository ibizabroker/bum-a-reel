enum ShortcutScope: CaseIterable, Identifiable, Sendable {
    case anyApp, panelOpen, switchSource

    var id: Self { self }

    var title: String {
        switch self {
        case .anyApp: "From any app"
        case .panelOpen: "While the panel is open"
        case .switchSource: "Switch source"
        }
    }
}

/// Everything the keyboard can do, in the order Settings lists it.
enum ShortcutAction: Hashable, Identifiable, Sendable {
    case togglePanel
    case next
    case previous
    case togglePlay
    case toggleMute
    case close
    case selectSource(ReelSource)

    static func all(sources: [ReelSource] = ReelSource.all) -> [ShortcutAction] {
        [.togglePanel, .next, .previous, .togglePlay, .toggleMute, .close] + sources.map(selectSource)
    }

    /// The actions the feed page carries out itself. Each id names the function on `window.bumAReel`.
    static let feedActions: [ShortcutAction] = [.next, .previous, .togglePlay, .toggleMute]

    var id: String {
        switch self {
        case .togglePanel: "togglePanel"
        case .next: "next"
        case .previous: "previous"
        case .togglePlay: "togglePlay"
        case .toggleMute: "toggleMute"
        case .close: "close"
        case .selectSource(let source): "source.\(source.id)"
        }
    }

    var title: String {
        switch self {
        case .togglePanel: "Show or hide the panel"
        case .next: "Next reel"
        case .previous: "Previous reel"
        case .togglePlay: "Play or pause"
        case .toggleMute: "Mute or unmute"
        case .close: "Close the panel"
        case .selectSource(let source): source.shortName
        }
    }

    var scope: ShortcutScope {
        switch self {
        case .togglePanel: .anyApp
        case .next, .previous, .togglePlay, .toggleMute, .close: .panelOpen
        case .selectSource: .switchSource
        }
    }

    var isEditable: Bool { self != .close }

    /// The panel and the global hotkey act inside text fields, where a bare letter is typing.
    var requiresNonTypingModifier: Bool {
        switch self {
        case .togglePanel, .selectSource: true
        default: false
        }
    }

    /// Keys the action answers to whatever the user chooses.
    var fixedChords: [KeyChord] {
        switch self {
        case .next: [KeyChord("arrowdown")]
        case .previous: [KeyChord("arrowup")]
        case .close: [KeyChord("escape")]
        default: []
        }
    }

    /// The global shortcut's default belongs to its library, which stores it, so it is nil here.
    func defaultChord(sources: [ReelSource]) -> KeyChord? {
        switch self {
        case .togglePanel: nil
        case .next: KeyChord("j")
        case .previous: KeyChord("k")
        case .togglePlay: KeyChord("space")
        case .toggleMute: KeyChord("m")
        case .close: KeyChord("escape")
        case .selectSource(let source):
            sources.firstIndex(of: source).flatMap { $0 < 9 ? KeyChord(String($0 + 1), .command) : nil }
        }
    }
}

/// Combinations the app's menus or standard text editing already use.
enum ReservedChords {
    static let reasons: [KeyChord: String] = [
        KeyChord("q", .command): "quits the app",
        KeyChord("w", .command): "closes the window",
        KeyChord(",", .command): "opens Settings",
        KeyChord("h", .command): "hides the app",
        KeyChord("m", .command): "minimizes the window",
        KeyChord("c", .command): "copies",
        KeyChord("v", .command): "pastes",
        KeyChord("x", .command): "cuts",
        KeyChord("a", .command): "selects all",
        KeyChord("z", .command): "undoes",
        KeyChord("z", [.command, .shift]): "redoes",
    ]
}
