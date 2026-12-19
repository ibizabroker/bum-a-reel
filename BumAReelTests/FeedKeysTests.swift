import Testing
import WebKit
@testable import Bum_a_Reel

@MainActor
struct FeedKeysTests {
    private func pageWithFeedScript(of source: ReelSource, at url: URL? = nil, keys: FeedKeys = .defaults) async throws -> WKWebView {
        let webView = WKWebView()
        webView.loadHTMLString("<body><video></video><input id='field'></body>", baseURL: url ?? source.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        for script in source.pageScripts(feedKeys: keys) { _ = try await webView.evaluateJavaScript(script + "; 0") }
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

@MainActor
struct ReboundFeedKeysTests {
    private static func keys(next: KeyChord) throws -> FeedKeys {
        let store = ShortcutStore.scratch()
        try store.assign(next, keyCode: 0, to: .next)
        return store.feedKeys
    }

    private func page(of source: ReelSource, keys: FeedKeys) async throws -> WKWebView {
        let webView = WKWebView()
        webView.loadHTMLString("<body><video></video><input id='field'></body>", baseURL: source.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        for script in source.pageScripts(feedKeys: keys) { _ = try await webView.evaluateJavaScript(script + "; 0") }
        _ = try await webView.evaluateJavaScript("window.bumAReel.next = () => { window.moved = (window.moved || 0) + 1 }; 0")
        return webView
    }

    /// How many times the feed moved after the key was pressed on `target`.
    private func moves(_ webView: WKWebView, _ event: String, on target: String = "document.body") async throws -> Int {
        let script = "\(target).dispatchEvent(new KeyboardEvent('keydown', Object.assign({ bubbles: true, cancelable: true }, \(event)))); window.moved || 0"
        let moved = try await webView.evaluateJavaScript(script) as? Int ?? -1
        _ = try await webView.evaluateJavaScript("window.moved = 0; 0")
        return moved
    }

    @Test(arguments: ReelSource.all)
    func theNewKeyMovesTheFeedAndTheOldOneStops(_ source: ReelSource) async throws {
        let webView = try await page(of: source, keys: Self.keys(next: KeyChord("l")))
        #expect(try await moves(webView, "{ key: 'l' }") == 1)
        #expect(try await moves(webView, "{ key: 'j' }") == 0)
        #expect(try await moves(webView, "{ key: 'ArrowDown' }") == 1)
    }

    @Test(arguments: ReelSource.all)
    func aModifiedKeyMovesTheFeedOnlyWithExactlyThoseModifiers(_ source: ReelSource) async throws {
        let webView = try await page(of: source, keys: Self.keys(next: KeyChord("l", [.command, .shift])))
        #expect(try await moves(webView, "{ key: 'L', metaKey: true, shiftKey: true }") == 1)
        #expect(try await moves(webView, "{ key: 'l', metaKey: true }") == 0)
        #expect(try await moves(webView, "{ key: 'l' }") == 0)
    }

    @Test func optionKeysMatchByTheirPhysicalKey() async throws {
        let webView = try await page(of: .instagram, keys: Self.keys(next: KeyChord("l", .option)))
        #expect(try await moves(webView, "{ key: '¬', code: 'KeyL', altKey: true }") == 1)
    }

    @Test(arguments: ReelSource.all)
    func aReboundPlainLetterStillLeavesATextFieldAlone(_ source: ReelSource) async throws {
        let webView = try await page(of: source, keys: Self.keys(next: KeyChord("l")))
        #expect(try await moves(webView, "{ key: 'l' }", on: "document.getElementById('field')") == 0)
    }

    @Test func aModifiedKeyStillLeavesATextFieldAlone() async throws {
        let webView = try await page(of: .instagram, keys: Self.keys(next: KeyChord("l", .command)))
        #expect(try await moves(webView, "{ key: 'l', metaKey: true }", on: "document.getElementById('field')") == 0)
    }

    @Test func aLoadedPageTakesNewKeysWithoutReloading() async throws {
        let webView = try await page(of: .instagram, keys: .defaults)
        let rebound = try Self.keys(next: KeyChord("l"))
        _ = try await webView.evaluateJavaScript(ReelCommand.setKeys(rebound).javaScript + "; 0")

        #expect(try await moves(webView, "{ key: 'l' }") == 1)
        #expect(try await moves(webView, "{ key: 'j' }") == 0)
    }

    @Test func leavesTheKeysAloneOffTheFeedWhenRebound() async throws {
        let webView = WKWebView()
        let source = ReelSource.instagram
        webView.loadHTMLString("<body></body>", baseURL: source.logins[0].url)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        for script in source.pageScripts(feedKeys: try Self.keys(next: KeyChord("l"))) { _ = try await webView.evaluateJavaScript(script + "; 0") }
        _ = try await webView.evaluateJavaScript("window.bumAReel.next = () => { window.moved = 1 }; 0")
        #expect(try await moves(webView, "{ key: 'l' }") == 0)
    }

    @Test func pageContentCannotChangeTheBindings() async throws {
        let webView = try await page(of: .instagram, keys: .defaults)
        _ = try await webView.evaluateJavaScript("window.webkit?.messageHandlers?.bumAReel?.postMessage({ keys: { next: [{ key: 'z', modifiers: [] }] } }); 0")
        try await Task.sleep(for: .milliseconds(100))
        #expect(ShortcutStore.scratch().chord(for: .next) == KeyChord("j"))
    }
}
