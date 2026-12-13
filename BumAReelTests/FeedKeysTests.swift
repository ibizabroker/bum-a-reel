import Testing
import WebKit
@testable import Bum_a_Reel

@MainActor
struct FeedKeysTests {
    private func pageWithFeedScript(of source: ReelSource, at url: URL? = nil) async throws -> WKWebView {
        let webView = WKWebView()
        webView.loadHTMLString("<body><video></video><input id='field'></body>", baseURL: url ?? source.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        for script in source.pageScripts { _ = try await webView.evaluateJavaScript(script + "; 0") }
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

    @Test(arguments: ReelSource.all)
    func mutesFromTheFeed(_ source: ReelSource) async throws {
        let webView = try await pageWithFeedScript(of: source)
        #expect(try await press("m", on: "document.body", in: webView))
    }

    @Test(arguments: ReelSource.all)
    func leavesTypingInATextFieldAlone(_ source: ReelSource) async throws {
        let webView = try await pageWithFeedScript(of: source)
        #expect(try await press("m", on: "document.getElementById('field')", in: webView) == false)
    }

    @Test(arguments: ReelSource.all)
    func leavesTheKeysAloneOffTheFeed(_ source: ReelSource) async throws {
        let webView = try await pageWithFeedScript(of: source, at: source.logins[0].url)
        #expect(try await press("m", on: "document.body", in: webView) == false)
    }

    private func isPausedAfterPagePlays(_ source: ReelSource, spacePresses: Int) async throws -> Bool {
        let webView = try await pageWithFeedScript(of: source)
        let space = "document.body.dispatchEvent(new KeyboardEvent('keydown', { key: ' ', bubbles: true }));"
        _ = try await webView.evaluateJavaScript(String(repeating: space, count: spacePresses) + "document.querySelector('video').play().catch(() => {}); 0")
        try await Task.sleep(for: .milliseconds(100))
        return try await webView.evaluateJavaScript("document.querySelector('video').paused") as? Bool ?? false
    }

    @Test(arguments: ReelSource.all)
    func keepsAReelPausedWithSpacePausedWhenThePagePlaysIt(_ source: ReelSource) async throws {
        #expect(try await isPausedAfterPagePlays(source, spacePresses: 2))
    }

    @Test(arguments: ReelSource.all)
    func letsThePagePlayAReelPlayedAgainWithSpace(_ source: ReelSource) async throws {
        #expect(try await isPausedAfterPagePlays(source, spacePresses: 3) == false)
    }

    private func isPausedWhenThePagePlays(_ source: ReelSource, after commands: [ReelCommand]) async throws -> Bool {
        let webView = try await pageWithFeedScript(of: source)
        let script = commands.map(\.javaScript).joined(separator: ";")
        _ = try await webView.evaluateJavaScript(script + "; document.querySelector('video').play().catch(() => {}); 0")
        try await Task.sleep(for: .milliseconds(100))
        return try await webView.evaluateJavaScript("document.querySelector('video').paused") as? Bool ?? false
    }

    @Test(arguments: ReelSource.all)
    func keepsAPausedFeedPausedWhenThePagePlaysIt(_ source: ReelSource) async throws {
        #expect(try await isPausedWhenThePagePlays(source, after: [.pause]))
        #expect(try await isPausedWhenThePagePlays(source, after: [.pause, .pause]))
    }

    @Test(arguments: ReelSource.all)
    func letsThePagePlayOnceTheFeedResumes(_ source: ReelSource) async throws {
        #expect(try await isPausedWhenThePagePlays(source, after: [.pause, .resume]) == false)
    }
}
