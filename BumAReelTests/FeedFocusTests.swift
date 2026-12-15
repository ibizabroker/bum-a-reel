import AppKit
import Testing
import WebKit
@testable import Bum_a_Reel

/// The panel stacks every loaded feed and shows one. Keys must reach the shown one.
@MainActor
struct FeedFocusTests {
    private func panel() async throws -> (NSWindow, shown: FeedWebView, hidden: FeedWebView) {
        let frame = CGRect(x: 0, y: 0, width: 300, height: 500)
        let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = NSView(frame: frame)
        let hidden = FeedWebView(frame: frame, configuration: WKWebViewConfiguration())
        hidden.isShown = false
        let shown = FeedWebView(frame: frame, configuration: WKWebViewConfiguration())
        for webView in [hidden, shown] {
            window.contentView?.addSubview(webView)
            webView.loadHTMLString("<button>Search</button>", baseURL: nil)
        }
        window.orderFrontRegardless()
        for _ in 0..<250 where hidden.isLoading || shown.isLoading { try await Task.sleep(for: .milliseconds(20)) }
        try #require(!hidden.isLoading && !shown.isLoading, "the test pages never finished loading")
        window.makeFirstResponder(shown)
        return (window, shown, hidden)
    }

    /// TikTok focuses a header button while it loads, even when another feed is shown.
    @Test func keepsTheKeysWhenAHiddenFeedFocusesAnElement() async throws {
        let (window, shown, hidden) = try await panel()
        _ = try await hidden.evaluateJavaScript("document.querySelector('button').focus(); 0")
        try await Task.sleep(for: .milliseconds(200))
        #expect(window.firstResponder === shown)
    }

    @Test func givesTheKeysToAFeedWhenItIsShown() async throws {
        let (window, shown, hidden) = try await panel()
        shown.isShown = false
        hidden.isShown = true
        #expect(window.firstResponder === hidden)
    }
}
