import Testing
@testable import Bum_a_Reel

@MainActor
struct IdleUnloaderTests {
    @Test func unloadsOnceClosedForTheTimeout() async throws {
        var unloads = 0
        let unloader = IdleUnloader(timeout: .milliseconds(50)) { unloads += 1 }
        unloader.panelClosed()
        for _ in 0..<50 where unloads == 0 {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(unloads == 1)
    }

    @Test func reopeningBeforeTheTimeoutKeepsTheFeeds() async throws {
        var unloads = 0
        let unloader = IdleUnloader(timeout: .milliseconds(200)) { unloads += 1 }
        unloader.panelClosed()
        try await Task.sleep(for: .milliseconds(50))
        unloader.panelOpening()
        try await Task.sleep(for: .milliseconds(400))
        #expect(unloads == 0)
    }

    @Test func closingAgainRestartsTheTimeout() async throws {
        var unloads = 0
        let unloader = IdleUnloader(timeout: .milliseconds(200)) { unloads += 1 }
        unloader.panelClosed()
        try await Task.sleep(for: .milliseconds(120))
        unloader.panelClosed()
        try await Task.sleep(for: .milliseconds(120))
        #expect(unloads == 0)
        try await Task.sleep(for: .milliseconds(300))
        #expect(unloads == 1)
    }
}
