import AppKit
import Testing
@testable import Bum_a_Reel

struct KeyChordTests {
    private func event(_ characters: String, keyCode: UInt16, _ flags: NSEvent.ModifierFlags = []) -> NSEvent? {
        NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
            characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: keyCode
        )
    }

    @Test(arguments: [
        (KeyChord("j"), "J"),
        (KeyChord("space"), "Space"),
        (KeyChord("1", .command), "⌘1"),
        (KeyChord("r", [.command, .shift, .control, .option]), "⌃⌥⇧⌘R"),
        (KeyChord("arrowdown"), "↓"),
        (KeyChord("escape"), "Esc"),
    ])
    func displaysModifiersInMacOSOrder(chord: KeyChord, expected: String) {
        #expect(chord.display == expected)
    }

    @Test func roundTripsThroughJSONWithNamedModifiers() throws {
        let chord = KeyChord("k", [.shift, .command])
        let data = try JSONEncoder().encode(chord)
        #expect(String(decoding: data, as: UTF8.self).contains(#"["shift","command"]"#))
        #expect(try JSONDecoder().decode(KeyChord.self, from: data) == chord)
    }

    @Test func rejectsAnUnknownModifierName() {
        let json = Data(#"{"key":"j","modifiers":["hyper"]}"#.utf8)
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(KeyChord.self, from: json) }
    }

    @Test func readsTheCharacterAndOnlyTheFourModifiers() throws {
        let chord = KeyChord(event: try #require(event("J", keyCode: 38, [.command, .capsLock, .function])))
        #expect(chord == KeyChord("j", .command))
    }

    @Test(arguments: [(UInt16(49), "space"), (126, "arrowup"), (125, "arrowdown"), (53, "escape")])
    func namesNonPrintingKeys(keyCode: UInt16, name: String) throws {
        #expect(KeyChord(event: try #require(event("\u{1b}", keyCode: keyCode)))?.key == name)
    }

    @Test(arguments: [(UInt16(48), "\t"), (36, "\r"), (51, "\u{7f}"), (122, "\u{F704}")])
    func hasNoChordForKeysWithoutACharacter(keyCode: UInt16, characters: String) throws {
        #expect(KeyChord(event: try #require(event(characters, keyCode: keyCode))) == nil)
    }
}
