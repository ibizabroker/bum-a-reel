import Foundation
import Testing
@testable import Bum_a_Reel

struct SelectedSourceStoreTests {
    let defaults = ScratchDefaults()

    @Test func startsEmpty() {
        #expect(SelectedSourceStore(defaults: defaults).id == nil)
    }

    @Test func remembersTheChoice() {
        SelectedSourceStore(defaults: defaults).id = "second"
        #expect(SelectedSourceStore(defaults: defaults).id == "second")
    }
}
