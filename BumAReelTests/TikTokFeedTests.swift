import AppKit
import Testing
import WebKit
@testable import Bum_a_Reel

/// A page shaped like TikTok's desktop feed: a side rail, a feed column with its own arrow buttons and player bar,
/// and a comment sidebar that stays in the page, empty, until comments open.
@MainActor
struct TikTokFeedTests {
    private static let page = """
    <style>
    html, body { margin: 0; height: 100%; } video { display: block; height: 100%; }
    #host { position: absolute; inset: 8px; pointer-events: none; }
    #actions { position: absolute; inset-inline-end: 20px; inset-block-end: 72px; width: 48px; height: 100px; }
    </style>
    <body>
    <div id="rail" class="a--DivSideNavContainer"></div>
    <div id="placeholder" class="a--DivSideNavPlaceholderContainer"></div>
    <main id="main" class="a--DivMainContainer" style="position: relative; min-width: 500px">
        <div id="column-list-container"><video></video></div>
        <button id="prev" data-e2e="feed-navigation-prev"></button>
        <button id="next" data-e2e="feed-navigation-next"></button>
        <div id="autoscroll" data-e2e="cinema-playback-control-autoscroll"></div>
        <div id="speed" data-e2e="cinema-playback-control-speed"></div>
        <div id="progress" data-e2e="anchoring-progress-bar"></div>
        <aside id="sidebar" class="a--AsideOneColumnSidebar"></aside>
    </main>
    <div id="host"><div id="actions" class="a--DivVerticalEngagement"><div style="width: 40px; height: 100px"></div></div></div>
    <script>
    window.clicks = [];
    for (const id of ['prev', 'next']) document.getElementById(id).addEventListener('click', () => clicks.push(id));
    </script>
    </body>
    """

    private func feedPage(_ html: String = page, at url: URL = ReelSource.tiktok.startURL) async throws -> WKWebView {
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 500))
        webView.loadHTMLString(html, baseURL: url)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        let scripts = [ReelSource.tiktok.styleScript] + ReelSource.tiktok.pageScripts()
        for script in scripts { _ = try await webView.evaluateJavaScript(script + "; 0") }
        return webView
    }

    private func press(_ keys: [String], in webView: WKWebView) async throws {
        let presses = keys.map { "document.body.dispatchEvent(new KeyboardEvent('keydown', { key: '\($0)', bubbles: true, cancelable: true }));" }
        _ = try await webView.evaluateJavaScript(presses.joined() + "0")
    }

    private func style(_ id: String, _ property: String, in webView: WKWebView) async throws -> String {
        try await webView.evaluateJavaScript("getComputedStyle(document.getElementById('\(id)')).\(property)") as? String ?? ""
    }

    @Test func stepsTheFeedThroughItsOwnArrowButtons() async throws {
        let webView = try await feedPage()
        try await press(["j", "ArrowDown", "k", "ArrowUp"], in: webView)
        #expect(try await webView.evaluateJavaScript("window.clicks") as? [String] == ["next", "next", "prev", "prev"])
    }

    @Test func stepsOnAWheelTurnToo() async throws {
        let webView = try await feedPage()
        _ = try await webView.evaluateJavaScript("document.body.dispatchEvent(new WheelEvent('wheel', { deltaY: 60, bubbles: true, cancelable: true })); 0")
        #expect(try await webView.evaluateJavaScript("window.clicks") as? [String] == ["next"])
    }

    @Test(arguments: ["rail", "placeholder", "prev", "next", "autoscroll", "speed"])
    func hidesTheDesktopChromeTheAppReplaces(_ id: String) async throws {
        let webView = try await feedPage()
        #expect(try await style(id, "display", in: webView) == "none")
    }

    /// Measured from the viewport's content edge, because `innerWidth` also counts a page scrollbar. A scrollbar takes
    /// layout space when macOS always shows scroll bars, as it does on a Mac with no trackpad, such as a CI runner.
    private func actionColumnInset(in webView: WKWebView) async throws -> Double? {
        try await webView.evaluateJavaScript("document.documentElement.clientWidth - document.getElementById('actions').getBoundingClientRect().right") as? Double
    }

    @Test func putsTheActionColumnsWidestItemTwelvePointsFromThePanelsEdge() async throws {
        let webView = try await feedPage()
        let inset = try await actionColumnInset(in: webView)
        let width = try await webView.evaluateJavaScript("document.getElementById('actions').getBoundingClientRect().width")
        #expect(inset == 12)
        #expect(width as? Double == 40)
    }

    @Test func leavesTheActionColumnOnPagesWithoutTheFeedColumn() async throws {
        let webView = try await feedPage(Self.page.replacingOccurrences(of: "id=\"column-list-container\"", with: ""))
        #expect(try await actionColumnInset(in: webView) == 28)
    }

    @Test func keepsTheProgressBar() async throws {
        let webView = try await feedPage()
        #expect(try await style("progress", "display", in: webView) != "none")
    }

    @Test func letsTheMainColumnShrinkToThePanel() async throws {
        let webView = try await feedPage()
        #expect(try await style("main", "minWidth", in: webView) == "0px")
    }

    @Test func overlaysOnlyAnOpenCommentSidebar() async throws {
        let webView = try await feedPage()
        #expect(try await style("sidebar", "position", in: webView) == "static")
        _ = try await webView.evaluateJavaScript("document.getElementById('sidebar').textContent = 'Comments'; 0")
        #expect(try await style("sidebar", "position", in: webView) == "absolute")
    }

    @Test func keepsTheChromeOnPagesWithoutTheFeedColumn() async throws {
        let webView = try await feedPage(Self.page.replacingOccurrences(of: "id=\"column-list-container\"", with: ""))
        #expect(try await style("rail", "display", in: webView) != "none")
        #expect(try await style("next", "display", in: webView) != "none")
    }

    @Test func keepsTheBackgroundOffTheFeedPath() async throws {
        let webView = try await feedPage(at: URL(string: "https://www.tiktok.com/@someone/video/1")!)
        let background = try await webView.evaluateJavaScript("getComputedStyle(document.documentElement).backgroundColor")
        #expect(background as? String != "rgb(0, 0, 0)")
    }

    /// TikTok's video stops on its last frame with `paused` and `ended` both false. Here its clock is under test control.
    private func videoNearItsEnd(paused: Bool = false) async throws -> WKWebView {
        let webView = try await feedPage()
        _ = try await webView.evaluateJavaScript("""
        const video = document.querySelector('video');
        window.clock = { time: 0, paused: \(paused) };
        Object.defineProperty(video, 'duration', { get: () => 10 });
        Object.defineProperty(video, 'paused', { get: () => clock.paused });
        Object.defineProperty(video, 'currentTime', { get: () => clock.time, set: (time) => { clock.time = time; } });
        window.tick = (time) => { clock.time = time; video.dispatchEvent(new Event('timeupdate')); };
        0
        """)
        return webView
    }

    private func time(after script: String, in webView: WKWebView) async throws -> Double {
        _ = try await webView.evaluateJavaScript(script + "; 0")
        try await Task.sleep(for: .milliseconds(800))
        return try await webView.evaluateJavaScript("clock.time") as? Double ?? -1
    }

    @Test func restartsAVideoStuckAtItsEnd() async throws {
        let webView = try await videoNearItsEnd()
        #expect(try await time(after: "tick(9.7); tick(10)", in: webView) == 0)
    }

    @Test func letsAVideoStillPlayingNearItsEndRunOn() async throws {
        let webView = try await videoNearItsEnd()
        #expect(try await time(after: "tick(9.7); setTimeout(() => { clock.time = 9.9; }, 200)", in: webView) == 9.9)
    }

    @Test func leavesAPausedVideoOnItsLastFrame() async throws {
        let webView = try await videoNearItsEnd(paused: true)
        #expect(try await time(after: "tick(10)", in: webView) == 10)
    }
}
