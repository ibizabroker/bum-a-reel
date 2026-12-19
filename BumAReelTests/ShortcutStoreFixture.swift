@testable import Bum_a_Reel

@MainActor
final class FakeGlobalShortcut: GlobalShortcutPort {
    static let standard = KeyChord("r", [.control, .option])

    var chord: KeyChord? = FakeGlobalShortcut.standard
    private(set) var suspensions: [Bool] = []
    private(set) var keyCode: Int?

    func set(_ chord: KeyChord, keyCode: Int) {
        self.chord = chord
        self.keyCode = keyCode
    }

    func reset() { chord = Self.standard }
    func setSuspended(_ suspended: Bool) { suspensions.append(suspended) }
}

extension ShortcutStore {
    static func scratch(defaults: ScratchDefaults = ScratchDefaults(), global: FakeGlobalShortcut = FakeGlobalShortcut(), sources: [ReelSource] = ReelSource.all) -> ShortcutStore {
        ShortcutStore(defaults: defaults, global: global, sources: sources)
    }
}
