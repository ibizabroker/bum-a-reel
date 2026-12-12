import Testing
import WebKit
@testable import Bum_a_Reel

@MainActor
struct FeedKeysTests {
    private func pageWithFeedScript(baseURL: URL = ReelSource.instagram.startURL) async throws -> WKWebView {
        let webView = WKWebView()
        webView.loadHTMLString("<body><video></video><input id='field'></body>", baseURL: baseURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        for script in ReelSource.instagram.pageScripts { _ = try await webView.evaluateJavaScript(script + "; 0") }
        return webView
    }

    private func press(_ key: String, on target: String, in webView: WKWebView) async throws -> Bool {
        let script = """
        window.bumAReel.setMuted(false);
        \(target).dispatchEvent(new KeyboardEvent('keydown', { key: '\(key)', bubbles: true, cancelable: true }));
        document.querySelector('video').muted
        """
        return try await webView.evaluateJavaScript(script) as? Bool ?? false
    }

    @Test func mutesFromTheFeed() async throws {
        let webView = try await pageWithFeedScript()
        #expect(try await press("m", on: "document.body", in: webView))
    }

    @Test func leavesTypingInATextFieldAlone() async throws {
        let webView = try await pageWithFeedScript()
        #expect(try await press("m", on: "document.getElementById('field')", in: webView) == false)
    }

    @Test func leavesTheKeysAloneOffTheFeed() async throws {
        let webView = try await pageWithFeedScript(baseURL: ReelSource.instagram.loginURL)
        #expect(try await press("m", on: "document.body", in: webView) == false)
    }

    private func isPausedAfterPagePlays(spacePresses: Int) async throws -> Bool {
        let webView = try await pageWithFeedScript()
        let space = "document.body.dispatchEvent(new KeyboardEvent('keydown', { key: ' ', bubbles: true }));"
        _ = try await webView.evaluateJavaScript(String(repeating: space, count: spacePresses) + "document.querySelector('video').play().catch(() => {}); 0")
        try await Task.sleep(for: .milliseconds(100))
        return try await webView.evaluateJavaScript("document.querySelector('video').paused") as? Bool ?? false
    }

    @Test func keepsAReelPausedWithSpacePausedWhenThePagePlaysIt() async throws {
        #expect(try await isPausedAfterPagePlays(spacePresses: 2))
    }

    @Test func letsThePagePlayAReelPlayedAgainWithSpace() async throws {
        #expect(try await isPausedAfterPagePlays(spacePresses: 3) == false)
    }

    private func isPausedWhenThePagePlays(after commands: [ReelCommand]) async throws -> Bool {
        let webView = try await pageWithFeedScript()
        let script = commands.map(\.javaScript).joined(separator: ";")
        _ = try await webView.evaluateJavaScript(script + "; document.querySelector('video').play().catch(() => {}); 0")
        try await Task.sleep(for: .milliseconds(100))
        return try await webView.evaluateJavaScript("document.querySelector('video').paused") as? Bool ?? false
    }

    @Test func keepsAPausedFeedPausedWhenThePagePlaysIt() async throws {
        #expect(try await isPausedWhenThePagePlays(after: [.pause]))
        #expect(try await isPausedWhenThePagePlays(after: [.pause, .pause]))
    }

    @Test func letsThePagePlayOnceTheFeedResumes() async throws {
        #expect(try await isPausedWhenThePagePlays(after: [.pause, .resume]) == false)
    }
}
