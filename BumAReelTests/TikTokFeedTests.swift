import AppKit
import Testing
import WebKit
@testable import Bum_a_Reel

/// A page shaped like TikTok's mobile feed: a header, a vertical Swiper of slides that share one moving video,
/// a tab bar and the "open the app" sheet.
@MainActor
struct TikTokFeedTests {
    private static let page = """
    <style>html, body { margin: 0; height: 100%; } video { display: block; height: 100%; }</style>
    <body>
    <div id="header"><div data-e2e="view-nav-arrow"></div></div>
    <div id="column" style="height: 100%; max-height: calc(100% - 49px)"><div data-e2e="video-card">
        <div class="swiper swiper-vertical"><div data-e2e="video-slide-active"><video></video></div><div></div></div>
    </div></div>
    <footer id="tabs"><div data-e2e="home-icon"></div></footer>
    <div id="sheet" data-e2e="fyp-launch-popup"></div>
    <script>
    window.moves = [];
    document.querySelector('.swiper-vertical').swiper = { slideNext: () => moves.push(1), slidePrev: () => moves.push(-1) };
    </script>
    </body>
    """

    private func feedPage(_ html: String = page, at url: URL = ReelSource.tiktok.startURL) async throws -> WKWebView {
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 500))
        webView.loadHTMLString(html, baseURL: url)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        let scripts = [ReelSource.tiktok.styleScript] + ReelSource.tiktok.pageScripts
        for script in scripts { _ = try await webView.evaluateJavaScript(script + "; 0") }
        return webView
    }

    private func press(_ keys: [String], in webView: WKWebView) async throws {
        let presses = keys.map { "document.body.dispatchEvent(new KeyboardEvent('keydown', { key: '\($0)', bubbles: true, cancelable: true }));" }
        _ = try await webView.evaluateJavaScript(presses.joined() + "0")
    }

    @Test func stepsTheFeedThroughItsSwiper() async throws {
        let webView = try await feedPage()
        try await press(["j", "ArrowDown", "k"], in: webView)
        #expect(try await webView.evaluateJavaScript("window.moves") as? [Int] == [1, 1, -1])
    }

    @Test func scrollsAFeedWithoutASwiperTheSharedWay() async throws {
        let webView = try await feedPage("""
        <body style="margin: 0"><div id="feed" style="height: 100vh; overflow-y: scroll"><div style="height: 300vh"><video></video></div></div></body>
        """)
        // Smooth scrolling barely runs in a web view outside a window on screen.
        let window = NSWindow(contentRect: webView.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = webView
        window.orderFrontRegardless()
        defer { window.close() }
        try await press(["j"], in: webView)
        var scrollTop = 0.0
        for _ in 0..<100 where scrollTop == 0 {
            try await Task.sleep(for: .milliseconds(50))
            scrollTop = try await webView.evaluateJavaScript("document.getElementById('feed').scrollTop") as? Double ?? 0
        }
        #expect(scrollTop > 0)
    }

    private func shownChrome(in webView: WKWebView) async throws -> [String] {
        try await webView.evaluateJavaScript("""
        ['header', 'tabs', 'sheet'].filter((id) => getComputedStyle(document.getElementById(id)).display !== 'none')
        """) as? [String] ?? []
    }

    @Test func hidesTheHeaderTabBarAndAppSheetOnTheFeed() async throws {
        let webView = try await feedPage()
        #expect(try await shownChrome(in: webView).isEmpty)
        let maxHeight = try await webView.evaluateJavaScript("getComputedStyle(document.getElementById('column')).maxHeight")
        #expect(maxHeight as? String == "none")
    }

    @Test func keepsTheHeaderTabBarAndBackgroundOffTheFeed() async throws {
        let webView = try await feedPage(at: URL(string: "https://www.tiktok.com/@someone")!)
        #expect(try await shownChrome(in: webView) == ["header", "tabs"])
        let background = try await webView.evaluateJavaScript("getComputedStyle(document.body).backgroundColor")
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
