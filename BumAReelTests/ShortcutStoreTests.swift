import Foundation
import Testing
@testable import Bum_a_Reel

@MainActor
struct ShortcutStoreTests {
    private let instagram = ShortcutAction.selectSource(.instagram)
    private let tiktok = ShortcutAction.selectSource(.tiktok)

    @Test func startsWithTheDocumentedDefaults() {
        let store = ShortcutStore.scratch()
        let shown = store.actions.map { "\($0.title): \(store.chord(for: $0)?.display ?? "-")" }
        #expect(shown == [
            "Show or hide the panel: ⌃⌥R", "Next reel: J", "Previous reel: K", "Play or pause: Space", "Mute or unmute: M",
            "Close the panel: Esc", "Instagram: ⌘1", "TikTok: ⌘2", "YouTube: ⌘3",
        ])
    }

    @Test func listsOneSourceRowPerSource() {
        let store = ShortcutStore.scratch(sources: [.instagram, .second])
        #expect(store.actions.suffix(2).map(\.title) == ["Instagram", "second"])
        #expect(store.chord(for: .selectSource(.second)) == KeyChord("2", .command))
    }

    @Test func savesARebindingAndAppliesItAtOnce() throws {
        let store = ShortcutStore.scratch()
        var heard = 0
        store.onChange { heard += 1 }

        try store.assign(KeyChord("l"), keyCode: 37, to: .next)

        #expect(store.chord(for: .next) == KeyChord("l"))
        #expect(store.action(for: KeyChord("l")) == .next)
        #expect(store.action(for: KeyChord("j")) == nil)
        #expect(store.feedKeys.chords["next"] == [KeyChord("l"), KeyChord("arrowdown")])
        #expect(heard == 1)
    }

    @Test func rememberedAcrossLaunches() throws {
        let defaults = ScratchDefaults()
        try ShortcutStore.scratch(defaults: defaults).assign(KeyChord("l", .shift), keyCode: 37, to: .next)

        let reopened = ShortcutStore.scratch(defaults: defaults)

        #expect(reopened.chord(for: .next) == KeyChord("l", .shift))
        #expect(reopened.chord(for: .previous) == KeyChord("k"))
    }

    @Test func bindingBackToTheDefaultLeavesNothingSaved() throws {
        let defaults = ScratchDefaults()
        let store = ShortcutStore.scratch(defaults: defaults)
        try store.assign(KeyChord("l"), keyCode: 37, to: .next)
        try store.assign(KeyChord("j"), keyCode: 38, to: .next)
        #expect(defaults.string(forKey: ShortcutStore.storageKey) == nil)
    }

    @Test func keepsTheGlobalShortcutThePortAlreadyHolds() {
        let global = FakeGlobalShortcut()
        global.chord = KeyChord("p", [.command, .shift])
        #expect(ShortcutStore.scratch(global: global).chord(for: .togglePanel) == KeyChord("p", [.command, .shift]))
    }

    @Test func savesTheGlobalShortcutThroughThePort() throws {
        let global = FakeGlobalShortcut()
        let store = ShortcutStore.scratch(global: global)

        try store.assign(KeyChord("u", [.control, .option]), keyCode: 32, to: .togglePanel)

        #expect(store.chord(for: .togglePanel) == KeyChord("u", [.control, .option]))
        #expect(global.chord == KeyChord("u", [.control, .option]))
        #expect(global.keyCode == 32)
    }

    @Test func refusesAKeyAnotherActionHasAndSaysWhich() {
        let store = ShortcutStore.scratch()
        #expect(throws: ShortcutRefusal.taken(KeyChord("k"), by: .previous)) { try store.assign(KeyChord("k"), keyCode: 40, to: .next) }
        #expect(ShortcutRefusal.taken(KeyChord("k"), by: .previous).message == "K is already used by Previous reel")
        #expect(store.chord(for: .next) == KeyChord("j"))
    }

    @Test func refusesTheGlobalShortcutOnAPanelKeyAndBack() {
        let store = ShortcutStore.scratch()
        let global = KeyChord("r", [.control, .option])
        #expect(throws: ShortcutRefusal.taken(global, by: .togglePanel)) { try store.assign(global, keyCode: 15, to: .toggleMute) }
        #expect(throws: ShortcutRefusal.taken(KeyChord("1", .command), by: instagram)) { try store.assign(KeyChord("1", .command), keyCode: 18, to: .togglePanel) }
    }

    @Test func refusesEscapeAndArrowsEverywhere() {
        let store = ShortcutStore.scratch()
        #expect(throws: ShortcutRefusal.arrowKey) { try store.assign(KeyChord("arrowup"), keyCode: 126, to: .previous) }
        #expect(throws: ShortcutRefusal.arrowKey) { try store.assign(KeyChord("arrowleft", .command), keyCode: 123, to: .toggleMute) }
        #expect(throws: ShortcutRefusal.unavailableKey) { try store.assign(KeyChord("escape"), keyCode: 53, to: .toggleMute) }
        #expect(ShortcutRefusal.arrowKey.message == "Arrow keys always change reels")
    }

    @Test func asksTheGlobalShortcutAndSourceKeysForAModifier() {
        let store = ShortcutStore.scratch()
        #expect(throws: ShortcutRefusal.needsModifier(.togglePanel)) { try store.assign(KeyChord("u"), keyCode: 32, to: .togglePanel) }
        #expect(throws: ShortcutRefusal.needsModifier(.togglePanel)) { try store.assign(KeyChord("u", .shift), keyCode: 32, to: .togglePanel) }
        #expect(throws: ShortcutRefusal.needsModifier(tiktok)) { try store.assign(KeyChord("t"), keyCode: 17, to: tiktok) }
        #expect(ShortcutRefusal.needsModifier(.togglePanel).message == "Add ⌃, ⌥ or ⌘, since this works in every app")
    }

    @Test func letsAFeedKeyBeBareOrModified() throws {
        let store = ShortcutStore.scratch()
        try store.assign(KeyChord("n"), keyCode: 45, to: .next)
        try store.assign(KeyChord("n", [.command, .shift]), keyCode: 45, to: .previous)
        #expect(store.feedKeys.chords["previous"]?.first == KeyChord("n", [.command, .shift]))
    }

    @Test(arguments: ["q", "w", ",", "c", "v", "x", "a", "z", "h", "m"])
    func refusesTheCommandKeysMenusAndEditingNeed(key: String) {
        let store = ShortcutStore.scratch()
        let chord = KeyChord(key, .command)
        #expect(throws: ShortcutRefusal.reserved(chord, ReservedChords.reasons[chord] ?? "")) { try store.assign(chord, keyCode: 0, to: .toggleMute) }
    }

    @Test func namesWhatAReservedKeyDoes() {
        let refusal = ShortcutStore.scratch().refusal(of: KeyChord("q", .command), for: .toggleMute)
        #expect(refusal?.message == "⌘Q is reserved, since it quits the app")
    }

    @Test func keepsTheOldKeyFreeOnceItMovesAway() throws {
        let store = ShortcutStore.scratch()
        try store.assign(KeyChord("l"), keyCode: 37, to: .next)
        try store.assign(KeyChord("j"), keyCode: 38, to: .toggleMute)
        #expect(store.action(for: KeyChord("j")) == .toggleMute)
    }

    @Test func restoreDefaultsResetsEveryKeyTheGlobalOneIncluded() throws {
        let defaults = ScratchDefaults()
        let global = FakeGlobalShortcut()
        let store = ShortcutStore.scratch(defaults: defaults, global: global)
        try store.assign(KeyChord("l"), keyCode: 37, to: .next)
        try store.assign(KeyChord("2", .option), keyCode: 19, to: tiktok)
        try store.assign(KeyChord("u", [.control, .option]), keyCode: 32, to: .togglePanel)
        var heard = 0
        store.onChange { heard += 1 }

        store.restoreDefaults()

        #expect(store.chord(for: tiktok) == KeyChord("2", .command))
        #expect(store.chord(for: .next) == KeyChord("j"))
        #expect(store.chord(for: .togglePanel) == FakeGlobalShortcut.standard)
        #expect(defaults.string(forKey: ShortcutStore.storageKey) == nil)
        #expect(heard == 1)
    }

    @Test func suspendsTheGlobalShortcutOnlyWhileRecording() {
        let global = FakeGlobalShortcut()
        let store = ShortcutStore.scratch(global: global)
        store.setRecording(true)
        store.setRecording(true)
        store.setRecording(false)
        store.setRecording(false)
        #expect(global.suspensions == [true, false])
    }

    @Test func ignoresSavedBindingsItWouldRefuse() throws {
        let defaults = ScratchDefaults()
        let saved: [String: KeyChord] = [
            "next": KeyChord("arrowleft"), "previous": KeyChord("q", .command), "toggleMute": KeyChord("n"),
            "source.tiktok": KeyChord("t"), "source.gone": KeyChord("g", .command), "close": KeyChord("x"),
        ]
        defaults.set(String(decoding: try JSONEncoder().encode(saved), as: UTF8.self), forKey: ShortcutStore.storageKey)

        let store = ShortcutStore.scratch(defaults: defaults)

        #expect(store.chord(for: .next) == KeyChord("j"))
        #expect(store.chord(for: .previous) == KeyChord("k"))
        #expect(store.chord(for: .toggleMute) == KeyChord("n"))
        #expect(store.chord(for: tiktok) == KeyChord("2", .command))
        #expect(store.chord(for: .close) == KeyChord("escape"))
    }

    @Test func fallsBackToDefaultsOnCorruptSavedData() {
        let defaults = ScratchDefaults()
        defaults.set("not json", forKey: ShortcutStore.storageKey)
        #expect(ShortcutStore.scratch(defaults: defaults).chord(for: .next) == KeyChord("j"))
    }

    @Test func dropsASavedKeyTwoActionsShare() throws {
        let defaults = ScratchDefaults()
        let saved: [String: KeyChord] = ["next": KeyChord("n"), "previous": KeyChord("n")]
        defaults.set(String(decoding: try JSONEncoder().encode(saved), as: UTF8.self), forKey: ShortcutStore.storageKey)

        let store = ShortcutStore.scratch(defaults: defaults)

        let owners = store.actions.filter { store.chord(for: $0) == KeyChord("n") }
        #expect(owners.count == 1)
    }
}
