import AppKit
import Testing
import WebKit
@testable import Bum_a_Reel

/// A feed that scrolls natively, with each reel at a pixel offset and no CSS scroll snap.
/// Instagram's own feed moves by drag gestures instead, so only the shared feed script runs here.
@MainActor
struct FeedResizeTests {
    private static let page = """
    <style>
    html, body { margin: 0; height: 100%; }
    #feed { position: relative; height: 100%; overflow-y: scroll; }
    #feed > div { position: absolute; top: 0; width: 100%; height: 100%; }
    </style>
    <body><div id="feed"></div><script>
    const feed = document.getElementById('feed');
    for (let i = 0; i < 20; i++) feed.insertAdjacentHTML('beforeend', '<div><video></video></div>');
    feed.insertAdjacentHTML('beforeend', '<span style="position: absolute; height: 2000%; width: 1px"></span>');
    const place = () => [...feed.children].forEach((reel, i) => reel.style.transform = `translateY(${i * feed.clientHeight}px)`);
    addEventListener('resize', place);
    place();
    </script></body>
    """

    private func feed(at size: CGSize) async throws -> (WKWebView, NSWindow) {
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        let webView = WKWebView(frame: CGRect(origin: .zero, size: size))
        window.contentView = webView
        window.orderFrontRegardless()
        webView.loadHTMLString(Self.page, baseURL: ReelSource.instagram.startURL)
        for _ in 0..<250 where webView.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!webView.isLoading, "the test page never finished loading")
        _ = try await webView.evaluateJavaScript(ReelSource.instagram.pageScripts()[0] + "; 0")
        return (webView, window)
    }

    /// The reel at the top of the feed, as a fraction when the feed sits between two reels.
    /// Smooth scrolling runs slowly in a window that is not on screen, so this waits for the expected reel.
    private func shownReel(in webView: WKWebView, expecting expected: Double) async throws -> Double {
        var reel = -1.0
        for _ in 0..<60 {
            reel = try await webView.evaluateJavaScript("feed.scrollTop / feed.clientHeight") as? Double ?? -1
            if reel == expected { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        return reel
    }

    private func run(_ command: ReelCommand, in webView: WKWebView) async throws {
        _ = try await webView.evaluateJavaScript(command.javaScript + "; 0")
    }

    private func resize(_ window: NSWindow, to size: CGSize) async throws {
        window.setContentSize(size)
        try await Task.sleep(for: .milliseconds(300))
    }

    @Test(arguments: [(PanelSize.small, PanelSize.large), (.large, .small)])
    func keepsTheShownReelWhenThePanelResizes(from: PanelSize, to: PanelSize) async throws {
        let (webView, window) = try await feed(at: from.videoSize)
        defer { window.close() }
        for reel in 1...3 {
            try await run(.next, in: webView)
            try #require(try await shownReel(in: webView, expecting: Double(reel)) == Double(reel))
        }

        try await resize(window, to: to.videoSize)
        #expect(try await shownReel(in: webView, expecting: 3) == 3)

        try await run(.next, in: webView)
        #expect(try await shownReel(in: webView, expecting: 4) == 4)
        try await run(.previous, in: webView)
        #expect(try await shownReel(in: webView, expecting: 3) == 3)
    }
}
