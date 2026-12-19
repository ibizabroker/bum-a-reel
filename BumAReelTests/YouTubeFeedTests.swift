import AppKit
import Testing
import WebKit
@testable import Bum_a_Reel

/// A page shaped like m.youtube.com/shorts: both top bars YouTube serves, the carousel's two hidden step buttons, a player that mutes
/// through its own API, one video and the action column.
@MainActor
struct YouTubeFeedTests {
    private static let page = """
    <style>
    html, body { margin: 0; height: 100%; } video { display: block; height: 100%; }
    #actions { position: fixed; right: 0; bottom: 0; width: 64px; padding: 0 4px 16px; box-sizing: border-box; display: flex; justify-content: flex-end; }
    #bar { width: 56px; display: flex; flex-direction: column; align-items: center; }
    #like { width: 32px; height: 32px; }
    </style>
    <body>
    <yt-top-bar-view-model>
        <ytm-home-logo id="logo"></ytm-home-logo>
        <div id="searchbox" class="ytTopBarViewModelSearchboxWrapper"></div>
        <div id="searchbutton" class="ytTopBarViewModelSearchButton"></div>
        <div class="ytTopBarViewModelTrailingButtons"><button-view-model id="more"></button-view-model></div>
    </yt-top-bar-view-model>
    <ytm-mobile-topbar-renderer>
        <header class="mobile-topbar-header">
            <ytm-home-logo id="mobilelogo"></ytm-home-logo>
            <div class="mobile-topbar-header-content non-search-mode">
                <button id="mobilesearchbutton" class="icon-button topbar-button-search-button"></button>
            </div>
        </header>
    </ytm-mobile-topbar-renderer>
    <yt-shorts-suggested-action-view-model id="pill"></yt-shorts-suggested-action-view-model>
    <yt-list-item-view-model id="openapp"><a href="https://youtube.com/shorts/x?feature=mweb_to_native"></a></yt-list-item-view-model>
    <yt-list-item-view-model id="captions"><a href="#captions"></a></yt-list-item-view-model>
    <div class="ytShortsCarouselShortsA11yNav">
        <button id="prev" class="ytShortsCarouselShortsA11yNavButton" aria-label="Vorheriges Video"></button>
        <button id="next" class="ytShortsCarouselShortsA11yNavButton" aria-label="Nächstes Video"></button>
    </div>
    <div id="movie_player"></div>
    <video muted></video>
    <div id="actions" class="ytReelPlayerOverlayViewModelActionsContainer"><div id="bar"><div id="like"></div></div></div>
    <script>
    window.clicks = [];
    window.calls = [];
    for (const id of ['prev', 'next']) document.getElementById(id).addEventListener('click', () => clicks.push(id));
    Object.assign(document.getElementById('movie_player'), {
        mute: () => calls.push('mute'),
        unMute: () => calls.push('unMute'),
        setSize: () => calls.push('setSize'),
    });
    </script>
    </body>
    """

    private static func bundledText(_ name: String, _ fileExtension: String) throws -> String {
        let url = try #require(Bundle.main.url(forResource: name, withExtension: fileExtension))
        return try String(contentsOf: url, encoding: .utf8)
    }

    private static func source() throws -> ReelSource {
        ReelSource(
            id: "youtube", displayName: "YouTube Shorts", shortName: "YouTube", iconAsset: "SourceInstagram", startURL: URL(string: "https://m.youtube.com/shorts")!,
            feedPath: "/shorts", logins: [], userAgent: "", dataStoreID: UUID(),
            injectedCSS: try bundledText("youtube", "css"), injectedJS: try bundledText("youtube", "js"),
            allowedHosts: ["youtube.com"], sessionCookieName: "LOGIN_INFO"
        )
    }

    private func feedPage(at url: URL = URL(string: "https://m.youtube.com/shorts")!) async throws -> (WKWebView, NSWindow) {
        let size = CGSize(width: 300, height: 500)
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        let webView = WKWebView(frame: CGRect(origin: .zero, size: size))
        window.contentView = webView
        window.orderFrontRegardless()
        webView.loadHTMLString(Self.page, baseURL: url)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        let source = try Self.source()
        for script in [source.styleScript] + source.pageScripts() { _ = try await webView.evaluateJavaScript(script + "; 0") }
        return (webView, window)
    }

    private func press(_ keys: [String], in webView: WKWebView) async throws {
        let presses = keys.map { "document.body.dispatchEvent(new KeyboardEvent('keydown', { key: '\($0)', bubbles: true, cancelable: true }));" }
        _ = try await webView.evaluateJavaScript(presses.joined() + "0")
    }

    private func strings(_ name: String, in webView: WKWebView) async throws -> [String] {
        try await webView.evaluateJavaScript("window.\(name)") as? [String] ?? []
    }

    private func display(_ id: String, in webView: WKWebView) async throws -> String {
        try await webView.evaluateJavaScript("getComputedStyle(document.getElementById('\(id)')).display") as? String ?? ""
    }

    @Test func stepsOncePerKeyThroughTheCarouselsOwnButtons() async throws {
        let (webView, _) = try await feedPage()
        try await press(["j", "ArrowDown", "k", "ArrowUp"], in: webView)
        #expect(try await strings("clicks", in: webView) == ["next", "next", "prev", "prev"])
    }

    @Test func stepsOncePerWheelTurn() async throws {
        let (webView, _) = try await feedPage()
        let turn = "document.body.dispatchEvent(new WheelEvent('wheel', { deltaY: 60, bubbles: true, cancelable: true }));"
        _ = try await webView.evaluateJavaScript(turn + turn + turn + "0")
        #expect(try await strings("clicks", in: webView) == ["next"])
    }

    @Test func putsTheChosenMuteBackThroughThePlayerWhenYouTubeChangesIt() async throws {
        let (webView, _) = try await feedPage()
        try await press(["m"], in: webView)
        _ = try await webView.evaluateJavaScript("document.querySelector('video').muted = true; 0")
        try await waitFor("calls.length >= 1", in: webView)
        #expect(try await strings("calls", in: webView) == ["unMute"])
    }

    @Test func mutesThroughThePlayerWhenYouTubeUnmutesAMutedFeed() async throws {
        let (webView, _) = try await feedPage()
        _ = try await webView.evaluateJavaScript("document.querySelector('video').muted = false; 0")
        try await waitFor("calls.length >= 1", in: webView)
        #expect(try await strings("calls", in: webView) == ["mute"])
    }

    @Test func leavesThePlayerAloneWhenTheVideoAlreadyHasTheChosenMute() async throws {
        let (webView, _) = try await feedPage()
        _ = try await webView.evaluateJavaScript("document.querySelector('video').dispatchEvent(new Event('volumechange')); 0")
        try await press(["m"], in: webView)
        try await Task.sleep(for: .milliseconds(200))
        #expect(try await strings("calls", in: webView) == [])
    }

    @Test func refitsThePlayerWhenThePanelResizes() async throws {
        let (webView, window) = try await feedPage()
        window.setContentSize(CGSize(width: 400, height: 600))
        try await waitFor("calls.includes('setSize')", in: webView)
        #expect(try await strings("calls", in: webView) == ["setSize"])
    }

    private func waitFor(_ condition: String, in webView: WKWebView) async throws {
        for _ in 0..<60 {
            if try await webView.evaluateJavaScript(condition) as? Bool == true { return }
            try await Task.sleep(for: .milliseconds(50))
        }
        Issue.record("\(condition) never held")
    }

    @Test(arguments: ["logo", "searchbox", "searchbutton", "mobilelogo", "mobilesearchbutton", "pill", "openapp"])
    func hidesTheChromeThatLeavesTheFeed(_ id: String) async throws {
        let (webView, _) = try await feedPage()
        #expect(try await display(id, in: webView) == "none")
    }

    @Test(arguments: ["more", "captions", "actions", "like"])
    func keepsTheMenuAndTheActionColumn(_ id: String) async throws {
        let (webView, _) = try await feedPage()
        #expect(try await display(id, in: webView) != "none")
    }

    @Test func keepsTheChromeOffTheFeedPath() async throws {
        let (webView, _) = try await feedPage(at: URL(string: "https://m.youtube.com/@someone/shorts")!)
        #expect(try await display("logo", in: webView) != "none")
        #expect(try await display("searchbox", in: webView) != "none")
        #expect(try await display("mobilelogo", in: webView) != "none")
        #expect(try await display("mobilesearchbutton", in: webView) != "none")
    }

    /// Measured from the viewport's content edge, because `innerWidth` also counts a page scrollbar. A scrollbar takes
    /// layout space when macOS always shows scroll bars, as it does on a Mac with no trackpad, such as a CI runner.
    private func actionButtonInset(in webView: WKWebView) async throws -> Double? {
        try await webView.evaluateJavaScript("document.documentElement.clientWidth - document.getElementById('like').getBoundingClientRect().right") as? Double
    }

    @Test func putsTheActionButtonsTwelvePointsFromThePanelsEdge() async throws {
        let (webView, _) = try await feedPage()
        #expect(try await actionButtonInset(in: webView) == 12)
    }

    @Test func leavesTheActionColumnOffTheFeedPath() async throws {
        let (webView, _) = try await feedPage(at: URL(string: "https://m.youtube.com/@someone/shorts")!)
        #expect(try await actionButtonInset(in: webView) == 16)
    }
}
