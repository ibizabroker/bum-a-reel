import Testing
@testable import Bum_a_Reel

@MainActor
struct ControlsModelTests {
    private func make() -> (ControlsModel, FakeGlobalShortcut) {
        let global = FakeGlobalShortcut()
        return (ControlsModel(store: .scratch(global: global)), global)
    }

    @Test func savesAFreeKeyAndStopsRecording() {
        let (model, global) = make()
        model.start(.next)
        model.receive(KeyChord("l"), keyCode: 37, for: .next)

        #expect(model.store.chord(for: .next) == KeyChord("l"))
        #expect(model.recording == nil)
        #expect(global.suspensions == [true, false])
    }

    @Test func staysRecordingAndSaysWhyWhenAKeyIsTaken() {
        let (model, _) = make()
        model.start(.next)
        model.receive(KeyChord("k"), keyCode: 40, for: .next)

        #expect(model.recording == .next)
        #expect(model.note(for: .next) == "K is already used by Previous reel")
        #expect(model.isRefused(.next))
        #expect(model.store.chord(for: .next) == KeyChord("j"))
    }

    @Test func escapeCancelsWithoutChangingAnything() {
        let (model, global) = make()
        model.start(.next)
        model.receive(KeyChord("escape"), keyCode: 53, for: .next)

        #expect(model.recording == nil)
        #expect(model.store.chord(for: .next) == KeyChord("j"))
        #expect(global.suspensions == [true, false])
    }

    @Test func aKeyWithNoCharacterIsRefused() {
        let (model, _) = make()
        model.start(.next)
        model.receive(nil, keyCode: 48, for: .next)
        #expect(model.note(for: .next) == "That key can't be used")
    }

    @Test func movingToAnotherFieldKeepsOnlyOneRowRecording() {
        let (model, global) = make()
        model.start(.next)
        model.start(.previous)
        model.receive(KeyChord("l"), keyCode: 37, for: .next)

        #expect(model.recording == .previous)
        #expect(model.store.chord(for: .next) == KeyChord("j"))
        #expect(global.suspensions == [true])
    }

    @Test func cancelAlwaysBringsTheGlobalShortcutBack() {
        let (model, global) = make()
        model.start(.togglePanel)
        model.cancel()
        model.cancel()
        #expect(global.suspensions == [true, false])
        #expect(model.note(for: .togglePanel) == nil)
    }

    @Test func restoreDefaultsEndsRecordingAndClearsTheMessage() {
        let (model, global) = make()
        model.start(.next)
        model.receive(KeyChord("k"), keyCode: 40, for: .next)
        model.restoreDefaults()

        #expect(model.recording == nil)
        #expect(model.note(for: .next) == nil)
        #expect(global.suspensions == [true, false])
    }
}
