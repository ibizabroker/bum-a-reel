import Foundation
import Testing
@testable import Bum_a_Reel

struct MuteStoreTests {
    let defaults = UserDefaults(suiteName: "MuteStoreTests-\(UUID())")!

    @Test func startsUnmuted() {
        #expect(MuteStore(defaults: defaults).isMuted == false)
    }

    @Test(arguments: [true, false])
    func remembersTheChoice(muted: Bool) {
        MuteStore(defaults: defaults).isMuted = muted
        #expect(MuteStore(defaults: defaults).isMuted == muted)
    }
}
