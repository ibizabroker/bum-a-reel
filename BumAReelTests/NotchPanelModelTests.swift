import Testing
@testable import Bum_a_Reel

@MainActor
struct NotchPanelModelTests {
    @Test func shrinkingForgetsThatLoginEnlargedThePanel() {
        let model = NotchPanelModel()
        model.isEnlarged = true
        model.enlargedForLogin = true

        model.isEnlarged = false

        #expect(!model.enlargedForLogin)
    }
}
