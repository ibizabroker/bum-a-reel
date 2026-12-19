import Foundation
import Observation

/// What a refused shortcut says in its row.
enum ShortcutRefusal: Error, Equatable {
    case arrowKey
    case unavailableKey
    case needsModifier(ShortcutAction)
    case reserved(KeyChord, String)
    case taken(KeyChord, by: ShortcutAction)

    var message: String {
        switch self {
        case .arrowKey: "Arrow keys always change reels"
        case .unavailableKey: "That key can't be used"
        case .needsModifier(let action):
            action == .togglePanel
                ? "Add ⌃, ⌥ or ⌘, since this works in every app"
                : "Add ⌃, ⌥ or ⌘, so typing in a login form never switches source"
        case .reserved(let chord, let reason): "\(chord.display) is reserved, since it \(reason)"
        case .taken(let chord, let action): "\(chord.display) is already used by \(action.title)"
        }
    }
}

/// The page's copy of the bindings, keyed by the action ids of `ShortcutAction.feedActions`.
struct FeedKeys: Hashable, Sendable {
    let chords: [String: [KeyChord]]

    init(chordFor: (ShortcutAction) -> KeyChord?) {
        chords = Dictionary(uniqueKeysWithValues: ShortcutAction.feedActions.map { action in
            (action.id, [chordFor(action)].compactMap { $0 } + action.fixedChords)
        })
    }

    static let defaults = FeedKeys { $0.defaultChord(sources: []) }

    /// A JavaScript object literal.
    var json: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(chords), let text = String(data: data, encoding: .utf8)
        else { preconditionFailure("Chords always encode as JSON") }
        return text
    }
}

/// The one place that knows every action, its default and the user's choice. Panel keys are saved here.
/// The global shortcut stays with its library so an existing user's choice carries over.
@MainActor
@Observable
final class ShortcutStore {
    /// Saved as JSON text, so a person or a script can read and set it with `defaults`.
    static let storageKey = "shortcutBindings"
    static let shared = ShortcutStore(defaults: .standard, global: KeyboardShortcutsPort())

    let actions: [ShortcutAction]
    private let sources: [ReelSource]
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let global: any GlobalShortcutPort
    @ObservationIgnored private var observers: [@MainActor () -> Void] = []
    private var overrides: [ShortcutAction: KeyChord] = [:]
    private var globalChord: KeyChord?
    private(set) var isRecording = false

    init(defaults: UserDefaults, global: any GlobalShortcutPort, sources: [ReelSource] = ReelSource.all) {
        self.defaults = defaults
        self.global = global
        self.sources = sources
        actions = ShortcutAction.all(sources: sources)
        globalChord = global.chord
        overrides = Self.loadOverrides(defaults, actions: actions)
        dropClashingOverrides()
    }

    func chord(for action: ShortcutAction) -> KeyChord? {
        switch action {
        case .togglePanel: globalChord
        default: overrides[action] ?? action.defaultChord(sources: sources)
        }
    }

    var feedKeys: FeedKeys { FeedKeys(chordFor: chord(for:)) }

    func action(for chord: KeyChord) -> ShortcutAction? {
        actions.first { self.chord(for: $0) == chord || $0.fixedChords.contains(chord) }
    }

    /// Runs after any change to what the page needs to know.
    func onChange(_ observer: @escaping @MainActor () -> Void) {
        observers.append(observer)
    }

    func refusal(of chord: KeyChord, for action: ShortcutAction) -> ShortcutRefusal? {
        if chord.isArrow { return .arrowKey }
        if chord.key == "escape" { return .unavailableKey }
        if action.requiresNonTypingModifier, chord.modifiers.isDisjoint(with: .nonTyping) { return .needsModifier(action) }
        if let reason = ReservedChords.reasons[chord] { return .reserved(chord, reason) }
        if let owner = actions.first(where: { $0 != action && (self.chord(for: $0) == chord || $0.fixedChords.contains(chord)) }) {
            return .taken(chord, by: owner)
        }
        return nil
    }

    /// Saves and applies a recorded key at once. `keyCode` is the physical key, which the global shortcut is stored by.
    func assign(_ chord: KeyChord, keyCode: Int, to action: ShortcutAction) throws(ShortcutRefusal) {
        guard action.isEditable else { throw .unavailableKey }
        if let refusal = refusal(of: chord, for: action) { throw refusal }
        if action == .togglePanel {
            global.set(chord, keyCode: keyCode)
            globalChord = global.chord
        } else {
            overrides[action] = chord == action.defaultChord(sources: sources) ? nil : chord
            save()
        }
        observers.forEach { $0() }
    }

    func restoreDefaults() {
        overrides = [:]
        save()
        global.reset()
        globalChord = global.chord
        observers.forEach { $0() }
    }

    /// The global shortcut would fire while its own replacement is typed, so it is off for the duration.
    func setRecording(_ recording: Bool) {
        guard recording != isRecording else { return }
        isRecording = recording
        global.setSuspended(recording)
    }

    private func save() {
        let saved = Dictionary(uniqueKeysWithValues: overrides.map { ($0.key.id, $0.value) })
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        defaults.set(saved.isEmpty ? nil : (try? encoder.encode(saved)).map { String(decoding: $0, as: UTF8.self) }, forKey: Self.storageKey)
    }

    private static func loadOverrides(_ defaults: UserDefaults, actions: [ShortcutAction]) -> [ShortcutAction: KeyChord] {
        guard let data = defaults.string(forKey: storageKey)?.data(using: .utf8),
              let saved = try? JSONDecoder().decode([String: KeyChord].self, from: data) else { return [:] }
        var loaded: [ShortcutAction: KeyChord] = [:]
        for action in actions where action.isEditable && action != .togglePanel {
            guard let chord = saved[action.id], !chord.isArrow, chord.key != "escape", ReservedChords.reasons[chord] == nil,
                  !action.requiresNonTypingModifier || !chord.modifiers.isDisjoint(with: .nonTyping) else { continue }
            loaded[action] = chord
        }
        return loaded
    }

    /// A saved file that two actions share a key in came from an older or edited build. The later choice goes.
    private func dropClashingOverrides() {
        for action in actions {
            guard let chord = overrides[action], refusal(of: chord, for: action) != nil else { continue }
            overrides[action] = nil
        }
    }
}
